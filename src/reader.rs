//! Bounded, read-only PE inspection without materializing raw section data.
use crate::{PeError, PeInfo, inspect_header};
use std::{
    fmt,
    io::{self, Read, Seek, SeekFrom},
};

/// Maximum resident header buffer, irrespective of input file length.
pub const MAX_HEADER_BYTES: usize = 1024 * 1024;

#[derive(Debug)]
pub enum InspectError {
    Format(PeError),
    Io(io::Error),
}

impl fmt::Display for InspectError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Format(e) => fmt::Display::fmt(e, f),
            Self::Io(e) => write!(f, "read failed: {e}"),
        }
    }
}

impl std::error::Error for InspectError {}

fn malformed(reason: &'static str) -> InspectError {
    InspectError::Format(PeError::Malformed(reason))
}

pub(crate) fn read_at<R: Read + Seek>(
    reader: &mut R,
    length: u64,
    offset: u64,
    buffer: &mut [u8],
    reason: &'static str,
) -> Result<(), InspectError> {
    if offset
        .checked_add(buffer.len() as u64)
        .is_none_or(|end| end > length)
    {
        return Err(malformed(reason));
    }
    reader
        .seek(SeekFrom::Start(offset))
        .map_err(InspectError::Io)?;
    reader.read_exact(buffer).map_err(|e| {
        if e.kind() == io::ErrorKind::UnexpectedEof {
            malformed(reason)
        } else {
            InspectError::Io(e)
        }
    })
}

/// Inspect a seekable file through at most 1 MiB of header data.
///
/// `length` must be a caller-observed file length. No raw section is read.
/// Any mutation to the backing file during the call is outside the snapshot
/// guarantee; callers using File should recheck metadata after this operation.
pub fn inspect_reader<R: Read + Seek>(reader: &mut R, length: u64) -> Result<PeInfo, InspectError> {
    let mut dos = [0u8; 64];
    read_at(reader, length, 0, &mut dos, "DOS header")?;
    if &dos[..2] != b"MZ" {
        return Err(malformed("DOS header"));
    }
    let pe_offset = u64::from(u32::from_le_bytes([
        dos[0x3c], dos[0x3d], dos[0x3e], dos[0x3f],
    ]));

    // PE signature + COFF header + first 64 bytes of optional header.
    const PREAMBLE_BYTES: usize = 4 + 20 + 64;
    if pe_offset
        .checked_add(PREAMBLE_BYTES as u64)
        .is_none_or(|end| end > MAX_HEADER_BYTES as u64)
    {
        return Err(malformed("header limit"));
    }
    let mut preamble = [0u8; PREAMBLE_BYTES];
    read_at(
        reader,
        length,
        pe_offset,
        &mut preamble,
        "PE signature or COFF header",
    )?;
    if &preamble[..4] != b"PE\0\0" {
        return Err(malformed("PE signature or COFF header"));
    }
    let section_count = u16::from_le_bytes([preamble[6], preamble[7]]);
    let optional_size = u16::from_le_bytes([preamble[20], preamble[21]]);
    if optional_size < 112 {
        return Err(malformed("PE32+ optional header"));
    }
    if section_count == 0 {
        return Err(malformed("section table or raw ranges"));
    }
    let header_length = u64::from(u32::from_le_bytes([
        preamble[84],
        preamble[85],
        preamble[86],
        preamble[87],
    ]));
    let needed = pe_offset
        .checked_add(24)
        .and_then(|x| x.checked_add(u64::from(optional_size)))
        .and_then(|x| x.checked_add(u64::from(section_count) * 40))
        .ok_or_else(|| malformed("section table or raw ranges"))?;
    if header_length > MAX_HEADER_BYTES as u64 {
        return Err(malformed("header limit"));
    }
    if header_length < needed || header_length > length {
        return Err(malformed("section table or raw ranges"));
    }
    let mut header = vec![0u8; header_length as usize];
    read_at(reader, length, 0, &mut header, "PE32+ header read")?;
    inspect_header(&header, length).map_err(InspectError::Format)
}
