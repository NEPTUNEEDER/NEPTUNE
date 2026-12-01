//! R227: bounded read-only PE32+ import DLL-name extraction.
//! This does not resolve imports, load DLLs, inspect exports, or execute code.
use crate::{
    PeError,
    reader::{InspectError, MAX_HEADER_BYTES, inspect_reader, read_at},
};
use std::io::{Read, Seek};

const MAX_MODULES: usize = 256;
const MAX_DIRECTORY_BYTES: usize = 1024 * 1024;
const MAX_MODULE_NAME: usize = 128;
const IMPORT_DESCRIPTOR_BYTES: usize = 20;

fn malformed(reason: &'static str) -> InspectError {
    InspectError::Format(PeError::Malformed(reason))
}
fn u16_at(data: &[u8], pos: usize) -> Result<u16, InspectError> {
    Ok(u16::from_le_bytes(
        data.get(pos..pos + 2)
            .ok_or_else(|| malformed("import header bounds"))?
            .try_into()
            .map_err(|_| malformed("import header width"))?,
    ))
}
fn u32_at(data: &[u8], pos: usize) -> Result<u32, InspectError> {
    Ok(u32::from_le_bytes(
        data.get(pos..pos + 4)
            .ok_or_else(|| malformed("import metadata bounds"))?
            .try_into()
            .map_err(|_| malformed("import metadata width"))?,
    ))
}
#[derive(Clone, Copy)]
struct Section {
    rva: u32,
    raw_offset: u32,
    raw_size: u32,
}
fn raw_offset(
    sections: &[Section],
    rva: u32,
    bytes: u32,
    file_size: u64,
    image_size: u32,
) -> Result<u64, InspectError> {
    let end = rva
        .checked_add(bytes)
        .ok_or_else(|| malformed("import RVA overflow"))?;
    if bytes == 0 || end > image_size {
        return Err(malformed("import range outside image"));
    }
    let mut found = None;
    for s in sections {
        let Some(relative) = rva.checked_sub(s.rva) else {
            continue;
        };
        if relative > s.raw_size || bytes > s.raw_size - relative {
            continue;
        }
        let start = u64::from(s.raw_offset) + u64::from(relative);
        if start
            .checked_add(u64::from(bytes))
            .is_none_or(|end| end > file_size)
        {
            return Err(malformed("import raw range beyond file"));
        }
        if found.replace(start).is_some() {
            return Err(malformed("ambiguous import section overlap"));
        }
    }
    found.ok_or_else(|| malformed("import metadata not backed by raw bytes"))
}
fn module_name<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
    image_size: u32,
    sections: &[Section],
    rva: u32,
) -> Result<String, InspectError> {
    let mut ascii = Vec::with_capacity(32);
    for i in 0..MAX_MODULE_NAME {
        let at = rva
            .checked_add(i as u32)
            .ok_or_else(|| malformed("module name RVA overflow"))?;
        let offset = raw_offset(sections, at, 1, file_size, image_size)?;
        let mut byte = [0u8; 1];
        read_at(
            reader,
            file_size,
            offset,
            &mut byte,
            "module name truncated",
        )?;
        match byte[0] {
            0 if !ascii.is_empty() => {
                return String::from_utf8(ascii).map_err(|_| malformed("invalid module name"));
            }
            0 => return Err(malformed("empty import module name")),
            b if !(0x21..=0x7e).contains(&b) || b == b'/' || b == b'\\' || b == b':' => {
                return Err(malformed("invalid import module name"));
            }
            b => ascii.push(b),
        }
    }
    Err(malformed("unterminated or oversized import module name"))
}

/// Read only DLL names from the PE32+ load-time import descriptor table.
/// Requires a caller-observed file size and reads at most 1 MiB of headers,
/// 257 twenty-byte import descriptors and 256 * 128 one-byte name reads.
/// API sets, forwarded exports, KnownDLLs and DLL search order are NOT modeled.
/// This is not a Windows loader or a guarantee of executable compatibility.
pub fn scan_import_names<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
) -> Result<Vec<String>, InspectError> {
    let info = inspect_reader(reader, file_size)?;
    if info.headers_size as usize > MAX_HEADER_BYTES {
        return Err(malformed("header limit"));
    }
    let mut header = vec![0u8; info.headers_size as usize];
    read_at(reader, file_size, 0, &mut header, "import header truncated")?;

    let pe = usize::try_from(u32_at(&header, 0x3c)?).map_err(|_| malformed("PE offset width"))?;
    let optional = pe
        .checked_add(24)
        .ok_or_else(|| malformed("optional header overflow"))?;
    let optional_size = usize::from(u16_at(&header, pe + 20)?);
    let count = u32_at(&header, optional + 108)?;
    if count <= 1 {
        return Ok(Vec::new());
    }
    if optional_size < 128 {
        return Err(malformed("import directory outside optional header"));
    }
    let import_rva = u32_at(&header, optional + 120)?;
    let import_size = u32_at(&header, optional + 124)?;
    if import_rva == 0 && import_size == 0 {
        return Ok(Vec::new());
    }
    if import_rva == 0 || import_size == 0 {
        return Err(malformed("partial import directory"));
    }
    if import_size < IMPORT_DESCRIPTOR_BYTES as u32 || import_size as usize > MAX_DIRECTORY_BYTES {
        return Err(malformed("import directory size limit"));
    }
    if import_size % IMPORT_DESCRIPTOR_BYTES as u32 != 0 {
        return Err(malformed("import directory descriptor alignment"));
    }
    if import_size as usize > (MAX_MODULES + 1) * IMPORT_DESCRIPTOR_BYTES {
        return Err(malformed("import descriptor count limit"));
    }
    let section_table = optional
        .checked_add(optional_size)
        .ok_or_else(|| malformed("section table overflow"))?;
    let mut sections = Vec::with_capacity(info.section_count as usize);
    for i in 0..usize::from(info.section_count) {
        let at = section_table
            .checked_add(i * 40)
            .ok_or_else(|| malformed("section table overflow"))?;
        sections.push(Section {
            rva: u32_at(&header, at + 12)?,
            raw_size: u32_at(&header, at + 16)?,
            raw_offset: u32_at(&header, at + 20)?,
        });
    }
    let mut names = Vec::new();
    let mut terminated = false;
    let descriptors = (import_size as usize / IMPORT_DESCRIPTOR_BYTES).min(MAX_MODULES + 1);
    for i in 0..descriptors {
        let offset = i
            .checked_mul(IMPORT_DESCRIPTOR_BYTES)
            .ok_or_else(|| malformed("import descriptor overflow"))?;
        let rva = import_rva
            .checked_add(offset as u32)
            .ok_or_else(|| malformed("import descriptor RVA overflow"))?;
        let source = raw_offset(
            &sections,
            rva,
            IMPORT_DESCRIPTOR_BYTES as u32,
            file_size,
            info.image_size,
        )?;
        let mut entry = [0u8; IMPORT_DESCRIPTOR_BYTES];
        read_at(
            reader,
            file_size,
            source,
            &mut entry,
            "import descriptor truncated",
        )?;
        if entry.iter().all(|byte| *byte == 0) {
            terminated = true;
            continue;
        }
        if terminated {
            return Err(malformed("data after import directory terminator"));
        }
        if names.len() == MAX_MODULES {
            return Err(malformed("too many import modules"));
        }
        let module_rva = u32_at(&entry, 12)?;
        if module_rva == 0 {
            return Err(malformed("missing import module RVA"));
        }
        names.push(module_name(
            reader,
            file_size,
            info.image_size,
            &sections,
            module_rva,
        )?);
    }
    if terminated {
        Ok(names)
    } else {
        Err(malformed("unterminated import descriptor table"))
    }
}
