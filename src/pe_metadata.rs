//! R222: bounded import and TLS metadata extraction from an inert synthetic PE32+ image.
//! This is not import resolution, TLS allocation, callback execution or a native loader.
use crate::image_map::{MapError, SyntheticImage, map_synthetic};

const MAX_MODULES: usize = 32;
const MAX_SYMBOLS: usize = 256;
const MAX_NAME_BYTES: usize = 128;
const MAX_CALLBACKS: usize = 32;
const MAX_TLS_TEMPLATE: usize = 65536;
const ORDINAL_FLAG64: u64 = 1 << 63;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ImportSymbol {
    Name { hint: u16, name: String },
    Ordinal(u16),
}
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ImportModule {
    pub dll: String,
    pub iat_rva: u32,
    pub symbols: Vec<ImportSymbol>,
}
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TlsMetadata {
    pub template: Vec<u8>,
    pub zero_fill: u32,
    pub index_rva: u32,
    /// Callback RVAs only. This module never invokes them.
    pub callbacks: Vec<u32>,
}
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SyntheticMetadata {
    pub imports: Vec<ImportModule>,
    pub tls: Option<TlsMetadata>,
}

fn invalid(reason: &'static str) -> MapError {
    MapError::Invalid(reason)
}
fn u16_at(b: &[u8], at: usize) -> Result<u16, MapError> {
    let part = b
        .get(
            at..at
                .checked_add(2)
                .ok_or_else(|| invalid("offset overflow"))?,
        )
        .ok_or_else(|| invalid("truncated metadata"))?;
    Ok(u16::from_le_bytes(
        part.try_into().map_err(|_| invalid("short u16"))?,
    ))
}
fn u32_at(b: &[u8], at: usize) -> Result<u32, MapError> {
    let part = b
        .get(
            at..at
                .checked_add(4)
                .ok_or_else(|| invalid("offset overflow"))?,
        )
        .ok_or_else(|| invalid("truncated metadata"))?;
    Ok(u32::from_le_bytes(
        part.try_into().map_err(|_| invalid("short u32"))?,
    ))
}
fn u64_at(b: &[u8], at: usize) -> Result<u64, MapError> {
    let part = b
        .get(
            at..at
                .checked_add(8)
                .ok_or_else(|| invalid("offset overflow"))?,
        )
        .ok_or_else(|| invalid("truncated metadata"))?;
    Ok(u64::from_le_bytes(
        part.try_into().map_err(|_| invalid("short u64"))?,
    ))
}
struct MetadataReader<'a> {
    input: &'a [u8],
    image: &'a SyntheticImage,
    section_table: usize,
    sections: usize,
    headers: usize,
}
impl<'a> MetadataReader<'a> {
    fn new(input: &'a [u8], image: &'a SyntheticImage) -> Result<Self, MapError> {
        let nt = u32_at(input, 0x3c)? as usize;
        let coff = nt
            .checked_add(4)
            .ok_or_else(|| invalid("coff offset overflow"))?;
        let optional = coff
            .checked_add(20)
            .ok_or_else(|| invalid("optional offset overflow"))?;
        let optional_size = usize::from(u16_at(input, coff + 16)?);
        let table = optional
            .checked_add(optional_size)
            .ok_or_else(|| invalid("section table overflow"))?;
        Ok(Self {
            input,
            image,
            section_table: table,
            sections: usize::from(u16_at(input, coff + 2)?),
            headers: u32_at(input, optional + 60)? as usize,
        })
    }
    /// Accept only image bytes which were present in the source file,
    /// including headers and raw section data. BSS or virtual padding is not metadata.
    fn backed(&self, rva: usize, length: usize) -> Result<&'a [u8], MapError> {
        // Image is borrowed from self; this fn may return its lifetime via the borrow.
        let end = rva
            .checked_add(length)
            .ok_or_else(|| invalid("metadata range overflow"))?;
        let slice = self
            .image
            .bytes
            .get(rva..end)
            .ok_or_else(|| invalid("metadata out of image"))?;
        if end <= self.headers {
            return Ok(slice);
        }
        for n in 0..self.sections {
            let sec = self.section_table + n * 40;
            let section_rva = u32_at(self.input, sec + 12)? as usize;
            let raw_size = u32_at(self.input, sec + 16)? as usize;
            if raw_size == 0 {
                continue;
            }
            if let Some(raw_end) = section_rva.checked_add(raw_size)
                && rva >= section_rva
                && end <= raw_end
            {
                return Ok(slice);
            }
        }
        Err(invalid("metadata not backed by raw bytes"))
    }
    fn directory(&self, index: usize) -> Result<Option<(usize, usize)>, MapError> {
        let nt = u32_at(self.input, 0x3c)? as usize;
        let opt = nt + 24;
        let size = usize::from(u16_at(self.input, nt + 4 + 16)?);
        let count = u32_at(self.input, opt + 108)? as usize;
        if index >= count {
            return Ok(None);
        }
        let delta = 112 + index * 8;
        if delta + 8 > size {
            return Err(invalid("directory outside optional header"));
        }
        let rva = u32_at(self.input, opt + delta)? as usize;
        let len = u32_at(self.input, opt + delta + 4)? as usize;
        if rva == 0 && len == 0 {
            return Ok(None);
        }
        if rva == 0 || len == 0 {
            return Err(invalid("partial data directory"));
        }
        self.backed(rva, len)?;
        Ok(Some((rva, len)))
    }
    fn name(&self, rva: usize) -> Result<String, MapError> {
        let mut b = Vec::new();
        for i in 0..MAX_NAME_BYTES {
            let off = rva
                .checked_add(i)
                .ok_or_else(|| invalid("name offset overflow"))?;
            let val = self.backed(off, 1)?[0];
            if val == 0 {
                if b.is_empty() {
                    return Err(invalid("empty metadata name"));
                }
                return String::from_utf8(b).map_err(|_| invalid("invalid metadata name"));
            }
            if !(0x21..=0x7e).contains(&val) {
                return Err(invalid("non-ascii metadata name"));
            }
            b.push(val);
        }
        Err(invalid("unterminated metadata name"))
    }
    fn va_to_rva(&self, va: u64, bytes: usize) -> Result<usize, MapError> {
        let delta = va
            .checked_sub(self.image.mapped_base)
            .ok_or_else(|| invalid("VA below mapped base"))?;
        let rva = usize::try_from(delta).map_err(|_| invalid("VA beyond address width"))?;
        let end = rva
            .checked_add(bytes)
            .ok_or_else(|| invalid("VA offset overflow"))?;
        if end > self.image.bytes.len() {
            return Err(invalid("VA beyond mapped image"));
        }
        Ok(rva)
    }
    fn imports(&self) -> Result<Vec<ImportModule>, MapError> {
        let Some((start, size)) = self.directory(1)? else {
            return Ok(Vec::new());
        };
        if size < 20 || !size.is_multiple_of(20) {
            return Err(invalid("invalid import descriptor directory size"));
        }
        let mut result = Vec::new();
        let mut terminated = false;
        for i in 0..size / 20 {
            let at = start + i * 20;
            let descriptor = self.backed(at, 20)?;
            if descriptor.iter().all(|x| *x == 0) {
                terminated = true;
                break;
            }
            if result.len() >= MAX_MODULES {
                return Err(invalid("too many import modules"));
            }
            let original = u32_at(&self.image.bytes, at)? as usize;
            let timestamp = u32_at(&self.image.bytes, at + 4)?;
            let forwarder = u32_at(&self.image.bytes, at + 8)?;
            let name_rva = u32_at(&self.image.bytes, at + 12)? as usize;
            let iat = u32_at(&self.image.bytes, at + 16)? as usize;
            if timestamp != 0 || forwarder != 0 {
                return Err(invalid("bound or forwarded import metadata unsupported"));
            }
            if name_rva == 0 || iat == 0 || !iat.is_multiple_of(8) {
                return Err(invalid("invalid import descriptor"));
            }
            let lookup = if original != 0 { original } else { iat };
            if !lookup.is_multiple_of(8) {
                return Err(invalid("unaligned import lookup table"));
            }
            let dll = self.name(name_rva)?;
            let mut symbols = Vec::new();
            let mut sentinel = false;
            for j in 0..=MAX_SYMBOLS {
                let delta = j.checked_mul(8).ok_or_else(|| invalid("thunk overflow"))?;
                let where_lookup = lookup
                    .checked_add(delta)
                    .ok_or_else(|| invalid("thunk overflow"))?;
                let where_iat = iat
                    .checked_add(delta)
                    .ok_or_else(|| invalid("IAT overflow"))?;
                self.backed(where_iat, 8)?;
                let lookup_bytes = self.backed(where_lookup, 8)?;
                let word = u64::from_le_bytes(
                    lookup_bytes
                        .try_into()
                        .map_err(|_| invalid("short thunk"))?,
                );
                if word == 0 {
                    sentinel = true;
                    break;
                }
                if j == MAX_SYMBOLS {
                    return Err(invalid("import symbols exceed limit"));
                }
                if word & ORDINAL_FLAG64 != 0 {
                    if word & !(ORDINAL_FLAG64 | 0xffff) != 0 || (word & 0xffff) == 0 {
                        return Err(invalid("invalid ordinal thunk"));
                    }
                    symbols.push(ImportSymbol::Ordinal(word as u16));
                } else {
                    let name_rva =
                        usize::try_from(word).map_err(|_| invalid("name RVA too large"))?;
                    let hint = u16::from_le_bytes(
                        self.backed(name_rva, 2)?
                            .try_into()
                            .map_err(|_| invalid("short import hint"))?,
                    );
                    let name = self.name(
                        name_rva
                            .checked_add(2)
                            .ok_or_else(|| invalid("name overflow"))?,
                    )?;
                    symbols.push(ImportSymbol::Name { hint, name });
                }
            }
            if !sentinel {
                return Err(invalid("unterminated import thunk table"));
            }
            result.push(ImportModule {
                dll,
                iat_rva: u32::try_from(iat).map_err(|_| invalid("IAT RVA overflow"))?,
                symbols,
            });
        }
        if !terminated {
            return Err(invalid("unterminated import descriptor table"));
        }
        Ok(result)
    }
    fn tls(&self) -> Result<Option<TlsMetadata>, MapError> {
        let Some((rva, size)) = self.directory(9)? else {
            return Ok(None);
        };
        if size < 40 {
            return Err(invalid("short TLS directory"));
        }
        let start = u64_at(&self.image.bytes, rva)?;
        let end = u64_at(&self.image.bytes, rva + 8)?;
        let index = u64_at(&self.image.bytes, rva + 16)?;
        let callbacks_va = u64_at(&self.image.bytes, rva + 24)?;
        let zero_fill = u32_at(&self.image.bytes, rva + 32)?;
        let flags = u32_at(&self.image.bytes, rva + 36)?;
        if flags != 0 {
            return Err(invalid("unsupported TLS alignment flags"));
        }
        if index == 0 || end < start || (start == 0) != (end == 0) {
            return Err(invalid("invalid TLS address range"));
        }
        let initialized =
            usize::try_from(end - start).map_err(|_| invalid("TLS template too large"))?;
        if initialized
            .checked_add(zero_fill as usize)
            .is_none_or(|n| n > MAX_TLS_TEMPLATE)
        {
            return Err(invalid("TLS template budget exceeded"));
        }
        let template = if initialized == 0 {
            Vec::new()
        } else {
            let rva = self.va_to_rva(start, initialized)?;
            self.backed(rva, initialized)?.to_vec()
        };
        let index_rva = self.va_to_rva(index, 4)?;
        if !index_rva.is_multiple_of(4) {
            return Err(invalid("unaligned TLS index"));
        }
        self.backed(index_rva, 4)?;
        let mut callbacks = Vec::new();
        if callbacks_va != 0 {
            let table = self.va_to_rva(callbacks_va, 8)?;
            if !table.is_multiple_of(8) {
                return Err(invalid("unaligned TLS callbacks"));
            }
            let mut terminated = false;
            for i in 0..=MAX_CALLBACKS {
                let off = table
                    .checked_add(i * 8)
                    .ok_or_else(|| invalid("TLS callback table overflow"))?;
                let callback = u64::from_le_bytes(
                    self.backed(off, 8)?
                        .try_into()
                        .map_err(|_| invalid("short TLS callback"))?,
                );
                if callback == 0 {
                    terminated = true;
                    break;
                }
                if i == MAX_CALLBACKS {
                    return Err(invalid("too many TLS callbacks"));
                }
                let rva = self.va_to_rva(callback, 1)?;
                self.backed(rva, 1)?;
                callbacks
                    .push(u32::try_from(rva).map_err(|_| invalid("TLS callback RVA overflow"))?);
            }
            if !terminated {
                return Err(invalid("unterminated TLS callback table"));
            }
        }
        Ok(Some(TlsMetadata {
            template,
            zero_fill,
            index_rva: u32::try_from(index_rva).map_err(|_| invalid("TLS index RVA overflow"))?,
            callbacks,
        }))
    }
}

/// Inspect imported names and TLS directory without resolving, allocating executable
/// pages, registering callbacks, mutating an IAT or executing any instruction.
pub fn inspect_synthetic_metadata(
    input: &[u8],
    mapped_base: u64,
) -> Result<SyntheticMetadata, MapError> {
    let mapped = map_synthetic(input, mapped_base)?;
    let reader = MetadataReader::new(input, &mapped)?;
    Ok(SyntheticMetadata {
        imports: reader.imports()?,
        tls: reader.tls()?,
    })
}
