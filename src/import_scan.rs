//! R228: bounded read-only PE32+ import DLL-name extraction.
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

/// R246: aggregate import-by-name and ordinal metadata without loading modules,
/// resolving exports or printing owner-specific symbol strings.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ImportSymbolCounts {
    pub modules: usize,
    pub named: usize,
    pub ordinal: usize,
}

/// A name-only candidate is NOT a resolved guest service or valid Xbox ABI.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct FirstHopCoverage {
    pub imports: ImportSymbolCounts,
    pub host_candidates: usize,
}

const MAX_THUNKS_PER_MODULE: usize = 4096;
const MAX_TOTAL_SYMBOLS: usize = 8192;
const MAX_SYMBOL_NAME: usize = 256;

fn valid_symbol_name<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
    image_size: u32,
    sections: &[Section],
    name_rva: u32,
) -> Result<([u8; MAX_SYMBOL_NAME], usize), InspectError> {
    // Stack-backed per-symbol ASCII. No symbol heap allocation or retained list.
    let mut ascii = [0u8; MAX_SYMBOL_NAME];
    for i in 0..MAX_SYMBOL_NAME {
        let rva = name_rva
            .checked_add(i as u32)
            .ok_or_else(|| malformed("import symbol name RVA overflow"))?;
        let source = raw_offset(sections, rva, 1, file_size, image_size)?;
        let mut byte = [0u8; 1];
        read_at(
            reader,
            file_size,
            source,
            &mut byte,
            "import symbol name truncated",
        )?;
        if byte[0] == 0 {
            return if i == 0 {
                Err(malformed("empty import symbol name"))
            } else {
                Ok((ascii, i))
            };
        }
        if !(0x21..=0x7e).contains(&byte[0]) {
            return Err(malformed("invalid import symbol name"));
        }
        ascii[i] = byte[0];
    }
    Err(malformed("unterminated import symbol name"))
}

/// Validated import borrowed only until the next callback.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum ImportIdentity<'a> {
    Name(&'a str),
    Ordinal(u16),
}

/// Stream validated import identities with one fixed stack-backed symbol buffer.
/// Only a successful complete scan is a publishable contract observation.
pub(crate) fn scan_import_symbols_with<R, F>(
    reader: &mut R,
    file_size: u64,
    mut visitor: F,
) -> Result<ImportSymbolCounts, InspectError>
where
    R: Read + Seek,
    F: FnMut(usize, usize, &str, ImportIdentity<'_>),
{
    // Reuse the validated descriptor termination, name, overlap and count gate.
    let modules = scan_import_names(reader, file_size)?;
    let mut summary = ImportSymbolCounts {
        modules: modules.len(),
        named: 0,
        ordinal: 0,
    };
    if modules.is_empty() {
        return Ok(summary);
    }
    let info = inspect_reader(reader, file_size)?;
    let mut header = vec![0u8; info.headers_size as usize];
    read_at(reader, file_size, 0, &mut header, "import header truncated")?;
    let pe = usize::try_from(u32_at(&header, 0x3c)?).map_err(|_| malformed("PE offset width"))?;
    let optional = pe
        .checked_add(24)
        .ok_or_else(|| malformed("optional header overflow"))?;
    let optional_size = usize::from(u16_at(&header, pe + 20)?);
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
    let table_rva = u32_at(&header, optional + 120)?;
    // Each descriptor owns a distinct writable IAT range, including its
    // terminating zero thunk. Reusing even that final cell is ambiguous.
    let mut iat_ranges: Vec<(u64, u64)> = Vec::with_capacity(modules.len());
    for (module, module_name) in modules.iter().enumerate() {
        let desc_rva = table_rva
            .checked_add((module * IMPORT_DESCRIPTOR_BYTES) as u32)
            .ok_or_else(|| malformed("import descriptor RVA overflow"))?;
        let source = raw_offset(
            &sections,
            desc_rva,
            IMPORT_DESCRIPTOR_BYTES as u32,
            file_size,
            info.image_size,
        )?;
        let mut desc = [0u8; IMPORT_DESCRIPTOR_BYTES];
        read_at(
            reader,
            file_size,
            source,
            &mut desc,
            "import descriptor truncated",
        )?;
        if u32_at(&desc, 4)? != 0 || u32_at(&desc, 8)? != 0 {
            return Err(malformed("bound import descriptor unsupported"));
        }
        let oft = u32_at(&desc, 0)?;
        let iat = u32_at(&desc, 16)?;
        if iat == 0 || iat % 8 != 0 || (oft != 0 && oft % 8 != 0) {
            return Err(malformed("missing or misaligned import thunk table"));
        }
        let lookup = if oft != 0 { oft } else { iat };
        let mut terminated = false;
        let mut iat_end = u64::from(iat);
        for index in 0..=MAX_THUNKS_PER_MODULE {
            let delta = (index as u32)
                .checked_mul(8)
                .ok_or_else(|| malformed("import thunk offset overflow"))?;
            let lookup_rva = lookup
                .checked_add(delta)
                .ok_or_else(|| malformed("import thunk RVA overflow"))?;
            let iat_rva = iat
                .checked_add(delta)
                .ok_or_else(|| malformed("IAT RVA overflow"))?;
            let offset = raw_offset(&sections, lookup_rva, 8, file_size, info.image_size)?;
            let iat_offset = raw_offset(&sections, iat_rva, 8, file_size, info.image_size)?;
            let mut thunk = [0u8; 8];
            let mut iat_bytes = [0u8; 8];
            read_at(
                reader,
                file_size,
                offset,
                &mut thunk,
                "import thunk truncated",
            )?;
            read_at(
                reader,
                file_size,
                iat_offset,
                &mut iat_bytes,
                "IAT thunk truncated",
            )?;
            if thunk != iat_bytes {
                return Err(malformed("bound or inconsistent import thunk"));
            }
            let value = u64::from_le_bytes(thunk);
            if value == 0 {
                iat_end = u64::from(iat_rva) + 8;
                terminated = true;
                break;
            }
            if index == MAX_THUNKS_PER_MODULE {
                return Err(malformed("too many imports per module"));
            }
            if summary.named + summary.ordinal == MAX_TOTAL_SYMBOLS {
                return Err(malformed("too many total import symbols"));
            }
            if value & (1u64 << 63) != 0 {
                if value & !((1u64 << 63) | 0xffff) != 0 {
                    return Err(malformed("invalid ordinal import thunk bits"));
                }
                summary.ordinal += 1;
                visitor(
                    module,
                    index,
                    module_name,
                    ImportIdentity::Ordinal(value as u16),
                );
            } else {
                let symbol_rva =
                    u32::try_from(value).map_err(|_| malformed("import symbol RVA width"))?;
                let source = raw_offset(&sections, symbol_rva, 2, file_size, info.image_size)?;
                let mut hint = [0u8; 2];
                read_at(
                    reader,
                    file_size,
                    source,
                    &mut hint,
                    "import hint truncated",
                )?;
                let name_rva = symbol_rva
                    .checked_add(2)
                    .ok_or_else(|| malformed("import symbol name RVA overflow"))?;
                let (name, length) =
                    valid_symbol_name(reader, file_size, info.image_size, &sections, name_rva)?;
                summary.named += 1;
                // SAFETY: valid_symbol_name admits only printable single-byte ASCII.
                // UTF-8 validation remains explicit instead of using unchecked conversion.
                let name = std::str::from_utf8(&name[..length])
                    .map_err(|_| malformed("invalid import symbol name"))?;
                visitor(module, index, module_name, ImportIdentity::Name(name));
            }
        }
        if !terminated {
            return Err(malformed("unterminated import thunk table"));
        }
        let iat_start = u64::from(iat);
        if iat_ranges
            .iter()
            .any(|&(start, end)| iat_start < end && start < iat_end)
        {
            return Err(malformed("overlapping import address tables"));
        }
        iat_ranges.push((iat_start, iat_end));
    }
    Ok(summary)
}

// R257: the reviewed Win64 DWORD WINAPI(void) prototypes from kernel32
// and ONE exact public API-set contract. This is a metadata classifier only.
// It NEVER resolves, loads, binds or executes any module or export.
pub(crate) fn reviewed_u32_void_module(module: &str) -> bool {
    module.eq_ignore_ascii_case("kernel32.dll")
        || module.eq_ignore_ascii_case("api-ms-win-core-processthreads-l1-1-0.dll")
}

pub(crate) fn reviewed_u32_void_contract(module: &str, name: &str) -> bool {
    reviewed_u32_void_module(module) && matches!(name, "GetCurrentProcessId" | "GetCurrentThreadId")
}

/// R253/R257 first-hop view reuses the same scanner as contract audit.
/// A reviewed prototype is NOT a bound host import or a boot grant.
pub fn scan_first_hop_coverage<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
) -> Result<FirstHopCoverage, InspectError> {
    let mut host_candidates = 0;
    let imports = scan_import_symbols_with(reader, file_size, |_, _, module, identity| {
        if let ImportIdentity::Name(name) = identity
            && reviewed_u32_void_contract(module, name)
        {
            host_candidates += 1;
        }
    })?;
    Ok(FirstHopCoverage {
        imports,
        host_candidates,
    })
}

/// Read-only bounded import thunk classification for unbound PE32+ imports.
/// A positive result is a metadata observation, NOT export resolution or boot.
pub fn scan_import_symbols<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
) -> Result<ImportSymbolCounts, InspectError> {
    scan_import_symbols_with(reader, file_size, |_, _, _, _| {})
}
