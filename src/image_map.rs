//! R220: bounded offline PE32+ image mapping for synthetic fixtures only.
//! No executable memory, imports, TLS callbacks, threads, or entry-point calls.
use crate::{
    PeError, inspect,
    reader::{InspectError, inspect_reader, read_at},
};
use std::{
    collections::BTreeSet,
    fmt,
    io::{Read, Seek},
};

pub const MAX_SYNTHETIC_IMAGE: usize = 16 * 1024 * 1024;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MapError {
    Pe(PeError),
    Invalid(&'static str),
    TooLarge,
}

impl fmt::Display for MapError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Pe(e) => write!(f, "{e}"),
            Self::Invalid(e) => write!(f, "unmappable image: {e}"),
            Self::TooLarge => write!(f, "synthetic image exceeds 16 MiB limit"),
        }
    }
}

impl std::error::Error for MapError {}

#[derive(Debug, PartialEq, Eq)]
pub struct SyntheticImage {
    pub bytes: Vec<u8>,
    pub preferred_base: u64,
    pub mapped_base: u64,
    pub entry_rva: u32,
    pub dir64_fixups: usize,
}

#[derive(Clone, Copy)]
struct Section {
    rva: usize,
    extent: usize,
    raw: usize,
    raw_size: usize,
}

fn bad(what: &'static str) -> MapError {
    MapError::Invalid(what)
}

fn u16_at(b: &[u8], p: usize) -> Result<u16, MapError> {
    Ok(u16::from_le_bytes(
        b.get(p..p.checked_add(2).ok_or_else(|| bad("offset overflow"))?)
            .ok_or_else(|| bad("truncated field"))?
            .try_into()
            .map_err(|_| bad("field width"))?,
    ))
}

fn u32_at(b: &[u8], p: usize) -> Result<u32, MapError> {
    Ok(u32::from_le_bytes(
        b.get(p..p.checked_add(4).ok_or_else(|| bad("offset overflow"))?)
            .ok_or_else(|| bad("truncated field"))?
            .try_into()
            .map_err(|_| bad("field width"))?,
    ))
}

fn u64_at(b: &[u8], p: usize) -> Result<u64, MapError> {
    Ok(u64::from_le_bytes(
        b.get(p..p.checked_add(8).ok_or_else(|| bad("offset overflow"))?)
            .ok_or_else(|| bad("truncated field"))?
            .try_into()
            .map_err(|_| bad("field width"))?,
    ))
}

fn span(start: usize, size: usize, limit: usize) -> Result<usize, MapError> {
    let end = start
        .checked_add(size)
        .ok_or_else(|| bad("range overflow"))?;
    if end > limit {
        return Err(bad("range exceeds bounds"));
    }
    Ok(end)
}

fn overlaps(a: usize, a_end: usize, b: usize, b_end: usize) -> bool {
    a < b_end && b < a_end
}

/// Build a deterministic data-only PE image. The input and output are both
/// capped at 16 MiB. This does not allocate executable memory or run code.
///
/// Conservatively rejects overlapping sections, nonstandard alignment,
/// unsupported relocation types, and relocation data not present on disk.
pub fn map_synthetic(input: &[u8], mapped_base: u64) -> Result<SyntheticImage, MapError> {
    if input.len() > MAX_SYNTHETIC_IMAGE {
        return Err(MapError::TooLarge);
    }
    let pe = inspect(input).map_err(MapError::Pe)?;
    let len = usize::try_from(pe.image_size).map_err(|_| MapError::TooLarge)?;
    if len > MAX_SYNTHETIC_IMAGE {
        return Err(MapError::TooLarge);
    }

    let nt = u32_at(input, 0x3c)? as usize;
    let coff = span(nt, 4, input.len())?;
    let opt = span(coff, 20, input.len())?;
    let opt_size = usize::from(u16_at(input, coff + 16)?);
    let opt_end = span(opt, opt_size, input.len())?;
    let table = opt_end;
    let headers = pe.headers_size as usize;
    let file_align = u32_at(input, opt + 36)? as usize;
    let section_align = u32_at(input, opt + 32)? as usize;
    if !file_align.is_power_of_two()
        || !(512..=65536).contains(&file_align)
        || !section_align.is_power_of_two()
        || section_align < file_align
    {
        return Err(bad("unsupported section/file alignment"));
    }

    let mut sections: Vec<Section> = Vec::with_capacity(pe.section_count as usize);
    for index in 0..pe.section_count as usize {
        let at = table
            .checked_add(index.checked_mul(40).ok_or_else(|| bad("section offset"))?)
            .ok_or_else(|| bad("section offset"))?;
        span(at, 40, headers)?;
        let virtual_size = u32_at(input, at + 8)? as usize;
        let rva = u32_at(input, at + 12)? as usize;
        let raw_size = u32_at(input, at + 16)? as usize;
        let raw = u32_at(input, at + 20)? as usize;
        let extent = virtual_size.max(raw_size);
        if extent == 0 || rva < headers || !rva.is_multiple_of(section_align) {
            return Err(bad("invalid section layout"));
        }
        let end = span(rva, extent, len)?;
        if raw_size != 0 {
            if !raw_size.is_multiple_of(file_align)
                || !raw.is_multiple_of(file_align)
                || raw < headers
            {
                return Err(bad("unaligned raw section"));
            }
            span(raw, raw_size, input.len())?;
        }
        for old in &sections {
            let old_end = span(old.rva, old.extent, len)?;
            if overlaps(rva, end, old.rva, old_end) {
                return Err(bad("overlapping virtual sections"));
            }
            if old.raw_size != 0
                && raw_size != 0
                && overlaps(raw, raw + raw_size, old.raw, old.raw + old.raw_size)
            {
                return Err(bad("overlapping raw sections"));
            }
        }
        sections.push(Section {
            rva,
            extent,
            raw,
            raw_size,
        });
    }

    let mut bytes = vec![0u8; len];
    bytes[..headers].copy_from_slice(&input[..headers]);
    for sec in &sections {
        if sec.raw_size != 0 {
            bytes[sec.rva..sec.rva + sec.raw_size]
                .copy_from_slice(&input[sec.raw..sec.raw + sec.raw_size]);
        }
    }

    let mut fixups = 0usize;
    if mapped_base != pe.image_base {
        // IMAGE_FILE_RELOCS_STRIPPED forbids rebasing this image.
        if u16_at(input, coff + 18)? & 0x0001 != 0 {
            return Err(bad("relocations stripped"));
        }
        // PE32+ data-directory table begins 112 bytes after optional header.
        let number_of_directories = u32_at(input, opt + 108)?;
        if number_of_directories <= 5 || opt_size < 112 + 6 * 8 {
            return Err(bad("missing relocation directory"));
        }
        let dir = span(opt, 112 + 5 * 8, opt_end)?;
        let reloc_rva = u32_at(input, dir)? as usize;
        let reloc_size = u32_at(input, dir + 4)? as usize;
        if reloc_size < 8 {
            return Err(bad("missing relocation directory"));
        }
        let reloc_end = span(reloc_rva, reloc_size, len)?;
        // Do not accept relocation metadata fabricated from zero-filled BSS.
        if !sections
            .iter()
            .any(|s| s.raw_size != 0 && reloc_rva >= s.rva && reloc_end <= s.rva + s.raw_size)
        {
            return Err(bad("relocations not backed by raw section"));
        }
        let mut cursor = reloc_rva;
        let mut patched = BTreeSet::new();
        while cursor < reloc_end {
            if reloc_end - cursor < 8 {
                return Err(bad("truncated relocation block"));
            }
            let page = u32_at(&bytes, cursor)? as usize;
            let block_size = u32_at(&bytes, cursor + 4)? as usize;
            if !page.is_multiple_of(4096)
                || block_size < 8
                || !(block_size - 8).is_multiple_of(2)
                || block_size > reloc_end - cursor
            {
                return Err(bad("invalid relocation block"));
            }
            let next = cursor + block_size;
            for at in (cursor + 8..next).step_by(2) {
                let item = u16_at(&bytes, at)?;
                let kind = item >> 12;
                if kind == 0 {
                    continue;
                }
                if kind != 10 {
                    return Err(bad("unsupported relocation type"));
                }
                let target = page
                    .checked_add(usize::from(item & 0xfff))
                    .ok_or_else(|| bad("relocation target overflow"))?;
                let end = span(target, 8, len)?;
                if !sections
                    .iter()
                    .any(|s| target >= s.rva && end <= s.rva + s.extent)
                    || overlaps(target, end, reloc_rva, reloc_end)
                {
                    return Err(bad("relocation target not in mapped section"));
                }
                if !patched.insert(target) {
                    return Err(bad("duplicate DIR64 relocation"));
                }
                let value = u64_at(&bytes, target)?;
                let delta = mapped_base.wrapping_sub(pe.image_base);
                bytes[target..end].copy_from_slice(&value.wrapping_add(delta).to_le_bytes());
                fixups += 1;
            }
            cursor = next;
        }
    }

    Ok(SyntheticImage {
        bytes,
        preferred_base: pe.image_base,
        mapped_base,
        entry_rva: pe.entry_rva,
        dir64_fixups: fixups,
    })
}

// R262: metadata-only sparse virtual image plan. Unlike map_synthetic,
// this never copies sections, allocates SizeOfImage, applies relocations,
// changes page protection or executes guest bytes. A plan is not admission.
pub const MAX_SPARSE_SECTIONS: usize = 256;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SparseSection {
    pub virtual_rva: u32,
    pub virtual_bytes: u32,
    pub raw_offset: u32,
    pub raw_bytes: u32,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SparseImagePlan {
    pub image_bytes: u32,
    pub header_bytes: u32,
    pub entry_rva: u32,
    pub raw_section_bytes: u64,
    pub zero_or_gap_bytes: u64,
    pub sections: Vec<SparseSection>,
}

fn layout_invalid(reason: &'static str) -> InspectError {
    InspectError::Format(PeError::Malformed(reason))
}
fn layout_dword(header: &[u8], at: usize) -> Result<u32, InspectError> {
    let bytes: [u8; 4] = header
        .get(
            at..at
                .checked_add(4)
                .ok_or_else(|| layout_invalid("layout offset overflow"))?,
        )
        .ok_or_else(|| layout_invalid("layout field bounds"))?
        .try_into()
        .map_err(|_| layout_invalid("layout field width"))?;
    Ok(u32::from_le_bytes(bytes))
}
fn layout_word(header: &[u8], at: usize) -> Result<u16, InspectError> {
    let bytes: [u8; 2] = header
        .get(
            at..at
                .checked_add(2)
                .ok_or_else(|| layout_invalid("layout offset overflow"))?,
        )
        .ok_or_else(|| layout_invalid("layout field bounds"))?
        .try_into()
        .map_err(|_| layout_invalid("layout field width"))?;
    Ok(u16::from_le_bytes(bytes))
}

/// Validate bounded PE32+ section geometry on an arbitrarily large seekable
/// input. Reads at most twice the <=1 MiB header prefix; no raw section data.
/// Does not prove relocations/imports/TLS/entry ABI or allow execution.
pub fn plan_read_only_image_layout<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
) -> Result<SparseImagePlan, InspectError> {
    let pe = inspect_reader(reader, file_size)?;
    if usize::from(pe.section_count) > MAX_SPARSE_SECTIONS {
        return Err(layout_invalid("sparse section count limit"));
    }
    let mut header = vec![0u8; pe.headers_size as usize];
    read_at(reader, file_size, 0, &mut header, "sparse header truncated")?;
    let nt = layout_dword(&header, 0x3c)? as usize;
    let optional = nt
        .checked_add(24)
        .ok_or_else(|| layout_invalid("layout offset overflow"))?;
    let opt_size = usize::from(layout_word(&header, nt + 20)?);
    let table = optional
        .checked_add(opt_size)
        .ok_or_else(|| layout_invalid("layout offset overflow"))?;
    let file_alignment = layout_dword(&header, optional + 36)?;
    let section_alignment = layout_dword(&header, optional + 32)?;
    if !file_alignment.is_power_of_two()
        || !(512..=65536).contains(&file_alignment)
        || !section_alignment.is_power_of_two()
        || section_alignment < file_alignment
    {
        return Err(layout_invalid("unsupported section/file alignment"));
    }
    if pe.headers_size % file_alignment != 0 || pe.image_size % section_alignment != 0 {
        return Err(layout_invalid("unaligned image/header size"));
    }
    let mut sections: Vec<SparseSection> = Vec::with_capacity(usize::from(pe.section_count));
    let mut raw_bytes = 0u64;
    for i in 0..usize::from(pe.section_count) {
        let at = table
            .checked_add(
                i.checked_mul(40)
                    .ok_or_else(|| layout_invalid("layout table overflow"))?,
            )
            .ok_or_else(|| layout_invalid("layout table overflow"))?;
        let virtual_size = layout_dword(&header, at + 8)?;
        let virtual_rva = layout_dword(&header, at + 12)?;
        let raw_size = layout_dword(&header, at + 16)?;
        let raw_offset = layout_dword(&header, at + 20)?;
        let extent = virtual_size.max(raw_size);
        if extent == 0 || virtual_rva < pe.headers_size || virtual_rva % section_alignment != 0 {
            return Err(layout_invalid("invalid section layout"));
        }
        let virtual_end = virtual_rva
            .checked_add(extent)
            .ok_or_else(|| layout_invalid("range exceeds image"))?;
        if virtual_end > pe.image_size {
            return Err(layout_invalid("range exceeds image"));
        }
        if raw_size != 0 {
            if raw_offset < pe.headers_size || raw_offset % file_alignment != 0 {
                return Err(layout_invalid("unaligned raw section"));
            }
            let raw_end = u64::from(raw_offset) + u64::from(raw_size);
            if raw_end > file_size {
                return Err(layout_invalid("raw section past input"));
            }
        }
        for old in &sections {
            let old_end = old.virtual_rva + old.virtual_bytes;
            if virtual_rva < old_end && old.virtual_rva < virtual_end {
                return Err(layout_invalid("overlapping virtual sections"));
            }
            if raw_size != 0 && old.raw_bytes != 0 {
                let raw_end = u64::from(raw_offset) + u64::from(raw_size);
                let old_end = u64::from(old.raw_offset) + u64::from(old.raw_bytes);
                if u64::from(raw_offset) < old_end && u64::from(old.raw_offset) < raw_end {
                    return Err(layout_invalid("overlapping raw sections"));
                }
            }
        }
        raw_bytes = raw_bytes
            .checked_add(u64::from(raw_size))
            .ok_or_else(|| layout_invalid("raw byte count overflow"))?;
        sections.push(SparseSection {
            virtual_rva,
            virtual_bytes: extent,
            raw_offset,
            raw_bytes: raw_size,
        });
    }
    // The checked, disjoint virtual spans imply the raw aggregate fits.
    let zero_or_gap_bytes = u64::from(pe.image_size)
        .checked_sub(u64::from(pe.headers_size))
        .and_then(|n| n.checked_sub(raw_bytes))
        .ok_or_else(|| layout_invalid("virtual accounting overflow"))?;
    Ok(SparseImagePlan {
        image_bytes: pe.image_size,
        header_bytes: pe.headers_size,
        entry_rva: pe.entry_rva,
        raw_section_bytes: raw_bytes,
        zero_or_gap_bytes,
        sections,
    })
}
