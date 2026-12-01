//! R221: bounded, read-only validation of synthetic PE32+ import and TLS metadata.
//! No DLL loads, symbol binding, TLS allocation, callbacks, or execution.
use crate::image_map::{MapError, SyntheticImage, map_synthetic};
use std::fmt;

const MAX_MODULES: usize = 256;
const MAX_THUNKS_PER_MODULE: usize = 4096;
const MAX_TOTAL_IMPORTS: usize = 8192; // bound duplicate-name allocations across DLLs
const MAX_CALLBACKS: usize = 128;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum DirectoryError {
    Image(MapError),
    Invalid(&'static str),
}
impl fmt::Display for DirectoryError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Image(e) => write!(f, "{e}"),
            Self::Invalid(why) => write!(f, "invalid PE directory: {why}"),
        }
    }
}
impl std::error::Error for DirectoryError {}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ImportSymbol {
    Name { hint: u16, name: String },
    Ordinal(u16),
}
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ImportModule {
    pub dll: String,
    pub symbols: Vec<ImportSymbol>,
}
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TlsMetadata {
    pub template_rva: u32,
    pub template_bytes: u32,
    pub zero_fill: u32,
    pub index_rva: u32,
    pub callback_rvas: Vec<u32>,
}
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DirectoryReport {
    pub imports: Vec<ImportModule>,
    pub tls: Option<TlsMetadata>,
}

#[derive(Clone, Copy)]
struct RawSpan {
    rva: usize,
    raw_len: usize,
    mapped_len: usize,
}
struct View<'a> {
    image: &'a SyntheticImage,
    sections: Vec<RawSpan>,
}
fn err(s: &'static str) -> DirectoryError {
    DirectoryError::Invalid(s)
}
fn slice(buf: &[u8], start: usize, count: usize) -> Result<&[u8], DirectoryError> {
    let end = start
        .checked_add(count)
        .ok_or_else(|| err("arithmetic overflow"))?;
    buf.get(start..end).ok_or_else(|| err("range out of image"))
}
fn read16(b: &[u8], start: usize) -> Result<u16, DirectoryError> {
    Ok(u16::from_le_bytes(
        slice(b, start, 2)?.try_into().map_err(|_| err("width"))?,
    ))
}
fn read32(b: &[u8], start: usize) -> Result<u32, DirectoryError> {
    Ok(u32::from_le_bytes(
        slice(b, start, 4)?.try_into().map_err(|_| err("width"))?,
    ))
}
fn read64(b: &[u8], start: usize) -> Result<u64, DirectoryError> {
    Ok(u64::from_le_bytes(
        slice(b, start, 8)?.try_into().map_err(|_| err("width"))?,
    ))
}
impl View<'_> {
    fn backed(&self, start: usize, count: usize) -> Result<&[u8], DirectoryError> {
        let b = slice(&self.image.bytes, start, count)?;
        if !self.sections.iter().any(|s| {
            start >= s.rva && start - s.rva <= s.raw_len && count <= s.raw_len - (start - s.rva)
        }) {
            return Err(err("metadata not backed by file bytes"));
        }
        Ok(b)
    }
    fn mapped_section(&self, start: usize, count: usize) -> Result<(), DirectoryError> {
        slice(&self.image.bytes, start, count)?;
        if !self.sections.iter().any(|s| {
            start >= s.rva
                && start - s.rva <= s.mapped_len
                && count <= s.mapped_len - (start - s.rva)
        }) {
            return Err(err("pointer outside mapped section"));
        }
        Ok(())
    }
    fn text(&self, rva: usize, max: usize) -> Result<String, DirectoryError> {
        let mut chars = Vec::new();
        for i in 0..max {
            let pos = rva
                .checked_add(i)
                .ok_or_else(|| err("string address overflow"))?;
            let byte = self.backed(pos, 1)?[0];
            if byte == 0 {
                if chars.is_empty() {
                    return Err(err("empty symbol or module name"));
                }
                return String::from_utf8(chars).map_err(|_| err("invalid ASCII"));
            }
            if !(0x21..=0x7e).contains(&byte) {
                return Err(err("unsupported nonprintable metadata name"));
            }
            chars.push(byte);
        }
        Err(err("unterminated metadata name"))
    }
    fn va_rva(&self, va: u64) -> Result<usize, DirectoryError> {
        let delta = va
            .checked_sub(self.image.mapped_base)
            .ok_or_else(|| err("VA below mapped base"))?;
        usize::try_from(delta).map_err(|_| err("VA outside addressable image"))
    }
}
fn dir(
    buf: &[u8],
    opt: usize,
    opt_size: usize,
    index: usize,
) -> Result<Option<(usize, usize)>, DirectoryError> {
    let n = read32(buf, opt + 108)? as usize;
    if n <= index {
        return Ok(None);
    }
    let off = 112usize
        .checked_add(
            index
                .checked_mul(8)
                .ok_or_else(|| err("dir offset overflow"))?,
        )
        .ok_or_else(|| err("dir offset overflow"))?;
    let end = off
        .checked_add(8)
        .ok_or_else(|| err("dir offset overflow"))?;
    if end > opt_size {
        return Err(err("directory count exceeds optional header"));
    }
    let rva = read32(buf, opt + off)? as usize;
    let size = read32(buf, opt + off + 4)? as usize;
    if rva == 0 && size == 0 {
        return Ok(None);
    }
    if rva == 0 || size == 0 {
        return Err(err("partial directory pointer"));
    }
    Ok(Some((rva, size)))
}
fn validate_imports(
    view: &View<'_>,
    dir: Option<(usize, usize)>,
) -> Result<Vec<ImportModule>, DirectoryError> {
    let Some((rva, size)) = dir else {
        return Ok(Vec::new());
    };
    if size < 20 || !size.is_multiple_of(20) || size / 20 > MAX_MODULES + 1 {
        return Err(err("import descriptor table length"));
    }
    view.backed(rva, size)?;
    let b = &view.image.bytes;
    let mut modules = Vec::new();
    let mut total_imports = 0usize;
    let mut terminated = false;
    for i in 0..size / 20 {
        let at = rva + i * 20;
        if slice(b, at, 20)?.iter().all(|&x| x == 0) {
            terminated = true;
            if slice(b, at, size - i * 20)?.iter().any(|&x| x != 0) {
                return Err(err("data after import directory terminator"));
            }
            break;
        }
        if modules.len() == MAX_MODULES {
            return Err(err("too many import modules"));
        }
        let lookup = read32(b, at)? as usize;
        // Reject prebound/forwarder descriptor metadata in the unbound subset.
        if read32(b, at + 4)? != 0 || read32(b, at + 8)? != 0 {
            return Err(err("bound import descriptor unsupported"));
        }
        let name = read32(b, at + 12)? as usize;
        let iat = read32(b, at + 16)? as usize;
        if name == 0 || iat == 0 {
            return Err(err("missing DLL name or IAT"));
        }
        let dll = view.text(name, 128)?;
        if dll.contains(['/', '\\', ':']) || dll == "." || dll == ".." {
            return Err(err("invalid DLL module name"));
        }
        let table = if lookup != 0 { lookup } else { iat };
        if !table.is_multiple_of(8) || !iat.is_multiple_of(8) {
            return Err(err("misaligned import thunk table"));
        }
        let mut symbols = Vec::new();
        let mut has_terminator = false;
        for idx in 0..=MAX_THUNKS_PER_MODULE {
            let offset = idx
                .checked_mul(8)
                .ok_or_else(|| err("thunk index overflow"))?;
            let at = table
                .checked_add(offset)
                .ok_or_else(|| err("thunk address overflow"))?;
            let at_iat = iat
                .checked_add(offset)
                .ok_or_else(|| err("IAT address overflow"))?;
            view.backed(at, 8)?;
            view.backed(at_iat, 8)?;
            let entry = read64(b, at)?;
            let binding = read64(b, at_iat)?;
            if entry != binding {
                return Err(err("bound or inconsistent import thunk"));
            }
            if entry == 0 {
                has_terminator = true;
                break;
            }
            if idx == MAX_THUNKS_PER_MODULE {
                return Err(err("too many imports"));
            }
            if total_imports == MAX_TOTAL_IMPORTS {
                return Err(err("too many total imports"));
            }
            let symbol = if entry & (1u64 << 63) != 0 {
                if entry & !(1u64 << 63 | 0xffff) != 0 {
                    return Err(err("invalid ordinal thunk bits"));
                }
                ImportSymbol::Ordinal(entry as u16)
            } else {
                let name_rva = usize::try_from(entry).map_err(|_| err("import name RVA width"))?;
                if entry > u32::MAX as u64 {
                    return Err(err("import name RVA width"));
                }
                view.backed(name_rva, 2)?;
                ImportSymbol::Name {
                    hint: read16(b, name_rva)?,
                    name: view.text(name_rva + 2, 256)?,
                }
            };
            symbols.push(symbol);
            total_imports += 1;
        }
        if !has_terminator {
            return Err(err("unterminated import lookup table"));
        }
        modules.push(ImportModule { dll, symbols });
    }
    if !terminated {
        return Err(err("unterminated import descriptor table"));
    }
    Ok(modules)
}
fn validate_tls(
    view: &View<'_>,
    dir: Option<(usize, usize)>,
) -> Result<Option<TlsMetadata>, DirectoryError> {
    let Some((rva, size)) = dir else {
        return Ok(None);
    };
    if size != 40 {
        return Err(err("unsupported TLS directory width"));
    }
    view.backed(rva, size)?;
    let b = &view.image.bytes;
    let start_va = read64(b, rva)?;
    let end_va = read64(b, rva + 8)?;
    let index_va = read64(b, rva + 16)?;
    let callbacks_va = read64(b, rva + 24)?;
    let zero_fill = read32(b, rva + 32)?;
    let characteristics = read32(b, rva + 36)?;
    if characteristics & !(0xf << 20) != 0 {
        return Err(err("unsupported TLS characteristics"));
    }
    if start_va == 0 && end_va != 0 || start_va != 0 && end_va == 0 {
        return Err(err("partial TLS template VA"));
    }
    if end_va < start_va {
        return Err(err("TLS template VA reversed"));
    }
    let (start_rva, template_len) = if start_va == 0 {
        (0, 0)
    } else {
        let offset = view.va_rva(start_va)?;
        let length =
            usize::try_from(end_va - start_va).map_err(|_| err("TLS template length overflow"))?;
        if length == 0 {
            // A non-null empty template still needs a valid mapped address.
            view.mapped_section(offset, 1)
                .map_err(|_| err("TLS zero-length template pointer outside image"))?;
        } else {
            view.backed(offset, length)?;
        }
        (offset, length)
    };
    if template_len
        .checked_add(zero_fill as usize)
        .is_none_or(|n| n > crate::image_map::MAX_SYNTHETIC_IMAGE)
    {
        return Err(err("TLS template exceeds image cap"));
    }
    if index_va == 0 {
        return Err(err("missing TLS index slot"));
    }
    let index_rva = view.va_rva(index_va)?;
    if !index_rva.is_multiple_of(4) {
        return Err(err("misaligned TLS index slot"));
    }
    view.mapped_section(index_rva, 4)?;
    let mut callbacks = Vec::new();
    if callbacks_va != 0 {
        let callbacks_rva = view.va_rva(callbacks_va)?;
        if !callbacks_rva.is_multiple_of(8) {
            return Err(err("misaligned TLS callback array"));
        }
        let mut terminated = false;
        for i in 0..=MAX_CALLBACKS {
            let pos = callbacks_rva
                .checked_add(i * 8)
                .ok_or_else(|| err("TLS callback overflow"))?;
            view.backed(pos, 8)?;
            let callback = read64(b, pos)?;
            if callback == 0 {
                terminated = true;
                break;
            }
            if i == MAX_CALLBACKS {
                return Err(err("too many TLS callbacks"));
            }
            let dest = view.va_rva(callback)?;
            // This supported data-only subset requires a file-backed callback
            // entry; a virtual zero-fill tail has no original instruction byte.
            view.backed(dest, 1)?;
            callbacks.push(u32::try_from(dest).map_err(|_| err("callback RVA width"))?);
        }
        if !terminated {
            return Err(err("unterminated TLS callback array"));
        }
    }
    Ok(Some(TlsMetadata {
        template_rva: u32::try_from(start_rva).map_err(|_| err("template RVA width"))?,
        template_bytes: u32::try_from(template_len).map_err(|_| err("template length width"))?,
        zero_fill,
        index_rva: u32::try_from(index_rva).map_err(|_| err("index RVA width"))?,
        callback_rvas: callbacks,
    }))
}

/// Inspect import and TLS metadata in a data-only, bounded mapped PE32+ image.
/// Does not invoke OS loader APIs or execute callbacks or imported functions.
pub fn inspect_synthetic_directories(
    input: &[u8],
    mapped_base: u64,
) -> Result<DirectoryReport, DirectoryError> {
    let image = map_synthetic(input, mapped_base).map_err(DirectoryError::Image)?;
    let nt = read32(input, 0x3c)? as usize;
    let opt = nt
        .checked_add(24)
        .ok_or_else(|| err("optional header overflow"))?;
    let opt_size = read16(input, nt + 4 + 16)? as usize;
    let section_header = opt
        .checked_add(opt_size)
        .ok_or_else(|| err("section table overflow"))?;
    let section_count = read16(input, nt + 4 + 2)? as usize;
    let mut sections = Vec::with_capacity(section_count);
    for i in 0..section_count {
        let at = section_header
            .checked_add(
                i.checked_mul(40)
                    .ok_or_else(|| err("section index overflow"))?,
            )
            .ok_or_else(|| err("section index overflow"))?;
        let rva = read32(input, at + 12)? as usize;
        let virtual_len = read32(input, at + 8)? as usize;
        let raw_len = read32(input, at + 16)? as usize;
        sections.push(RawSpan {
            rva,
            raw_len,
            mapped_len: virtual_len.max(raw_len),
        });
    }
    let view = View {
        image: &image,
        sections,
    };
    let imports = validate_imports(&view, dir(input, opt, opt_size, 1)?)?;
    let tls = validate_tls(&view, dir(input, opt, opt_size, 9)?)?;
    Ok(DirectoryReport { imports, tls })
}
