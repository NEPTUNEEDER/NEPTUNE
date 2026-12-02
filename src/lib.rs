//! Independent bounded PE32+ inspection, offline synthetic mapping and metadata.
//! R230 native_entry is a fixed-code Windows AMD64 probe, not a game loader.
//! Original code; do not execute unknown PE bytes or inherited game payloads.

pub mod dxgi_admission;
pub mod frame_timing;
pub mod gpu_trace;
#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
pub mod host_export;
pub mod image_map;
pub mod import_contract;
pub mod import_scan;
pub mod minidump;
#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
pub mod native_entry;
pub mod pe_directories;
pub mod reader;
#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
pub mod sparse_vm;
#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
pub mod thread_abi;
pub mod work_budget;

use std::fmt;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PeError {
    Malformed(&'static str),
    UnsupportedMachine(u16),
}

impl fmt::Display for PeError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Malformed(reason) => write!(f, "malformed image: {reason}"),
            Self::UnsupportedMachine(machine) => {
                write!(f, "unsupported machine: 0x{machine:04x}")
            }
        }
    }
}

impl std::error::Error for PeError {}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct PeInfo {
    pub image_base: u64,
    pub entry_rva: u32,
    pub image_size: u32,
    pub headers_size: u32,
    pub section_count: u16,
}

fn bytes<const N: usize>(
    input: &[u8],
    offset: usize,
    error: &'static str,
) -> Result<[u8; N], PeError> {
    let end = offset.checked_add(N).ok_or(PeError::Malformed(error))?;
    input
        .get(offset..end)
        .ok_or(PeError::Malformed(error))?
        .try_into()
        .map_err(|_| PeError::Malformed(error))
}

fn u16_at(input: &[u8], offset: usize, error: &'static str) -> Result<u16, PeError> {
    Ok(u16::from_le_bytes(bytes(input, offset, error)?))
}

fn u32_at(input: &[u8], offset: usize, error: &'static str) -> Result<u32, PeError> {
    Ok(u32::from_le_bytes(bytes(input, offset, error)?))
}

fn u64_at(input: &[u8], offset: usize, error: &'static str) -> Result<u64, PeError> {
    Ok(u64::from_le_bytes(bytes(input, offset, error)?))
}

pub fn inspect(input: &[u8]) -> Result<PeInfo, PeError> {
    inspect_header(input, input.len() as u64)
}

/// Inspect the PE header prefix against the complete file length.
/// Raw section contents are not read.
pub fn inspect_header(header: &[u8], file_size: u64) -> Result<PeInfo, PeError> {
    let input = header;
    const INVALID_DOS: &str = "DOS header";
    const INVALID_PE: &str = "PE signature or COFF header";
    const INVALID_OPTIONAL: &str = "PE32+ optional header";
    const INVALID_SECTIONS: &str = "section table or raw ranges";

    if input.get(..2) != Some(b"MZ".as_slice()) {
        return Err(PeError::Malformed(INVALID_DOS));
    }
    let pe_offset = usize::try_from(u32_at(input, 0x3c, INVALID_DOS)?)
        .map_err(|_| PeError::Malformed(INVALID_DOS))?;
    let coff = pe_offset
        .checked_add(4)
        .ok_or(PeError::Malformed(INVALID_PE))?;
    if input.get(pe_offset..coff) != Some(b"PE\0\0".as_slice()) {
        return Err(PeError::Malformed(INVALID_PE));
    }
    let coff_end = coff.checked_add(20).ok_or(PeError::Malformed(INVALID_PE))?;
    if input.get(coff..coff_end).is_none() {
        return Err(PeError::Malformed(INVALID_PE));
    }
    let machine = u16_at(input, coff, INVALID_PE)?;
    if machine != 0x8664 {
        return Err(PeError::UnsupportedMachine(machine));
    }
    let section_count = u16_at(input, coff + 2, INVALID_PE)?;
    if section_count == 0 {
        return Err(PeError::Malformed(INVALID_SECTIONS));
    }
    let opt_size = usize::from(u16_at(input, coff + 16, INVALID_PE)?);
    let optional_end = coff_end
        .checked_add(opt_size)
        .ok_or(PeError::Malformed(INVALID_OPTIONAL))?;
    if opt_size < 112 || input.get(coff_end..optional_end).is_none() {
        return Err(PeError::Malformed(INVALID_OPTIONAL));
    }
    if u16_at(input, coff_end, INVALID_OPTIONAL)? != 0x20b {
        return Err(PeError::Malformed(INVALID_OPTIONAL));
    }
    let entry_rva = u32_at(input, coff_end + 16, INVALID_OPTIONAL)?;
    let image_base = u64_at(input, coff_end + 24, INVALID_OPTIONAL)?;
    let section_alignment = u32_at(input, coff_end + 32, INVALID_OPTIONAL)?;
    let file_alignment = u32_at(input, coff_end + 36, INVALID_OPTIONAL)?;
    let image_size = u32_at(input, coff_end + 56, INVALID_OPTIONAL)?;
    let headers_size = u32_at(input, coff_end + 60, INVALID_OPTIONAL)?;
    if section_alignment == 0
        || file_alignment == 0
        || image_size < headers_size
        || headers_size == 0
        || usize::try_from(headers_size)
            .ok()
            .is_none_or(|n| n > input.len())
        || u64::from(headers_size) > file_size
        || (entry_rva != 0 && entry_rva >= image_size)
    {
        return Err(PeError::Malformed(INVALID_OPTIONAL));
    }
    let table_bytes = usize::from(section_count)
        .checked_mul(40)
        .ok_or(PeError::Malformed(INVALID_SECTIONS))?;
    let table_end = optional_end
        .checked_add(table_bytes)
        .ok_or(PeError::Malformed(INVALID_SECTIONS))?;
    if table_end
        > usize::try_from(headers_size).map_err(|_| PeError::Malformed(INVALID_SECTIONS))?
        || input.get(optional_end..table_end).is_none()
    {
        return Err(PeError::Malformed(INVALID_SECTIONS));
    }
    for index in 0..usize::from(section_count) {
        let at = optional_end + index * 40;
        let virtual_size = u32_at(input, at + 8, INVALID_SECTIONS)?;
        let virtual_address = u32_at(input, at + 12, INVALID_SECTIONS)?;
        let raw_size = u32_at(input, at + 16, INVALID_SECTIONS)?;
        let raw_start = u32_at(input, at + 20, INVALID_SECTIONS)?;
        if virtual_address
            .checked_add(virtual_size)
            .is_none_or(|end| end > image_size)
        {
            return Err(PeError::Malformed(INVALID_SECTIONS));
        }
        if raw_size != 0 {
            let end = raw_start
                .checked_add(raw_size)
                .ok_or(PeError::Malformed(INVALID_SECTIONS))?;
            if raw_start < headers_size || u64::from(end) > file_size {
                return Err(PeError::Malformed(INVALID_SECTIONS));
            }
        }
    }
    Ok(PeInfo {
        image_base,
        entry_rva,
        image_size,
        headers_size,
        section_count,
    })
}
