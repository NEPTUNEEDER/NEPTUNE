//! R260: read-only Windows x64 minidump exception and RSDS module identity.
//! Never attempts stack unwinding, symbol loading, title execution or dump mutation.
//! Only fixed MINIDUMP_EXCEPTION_STREAM, MODULE_LIST and SYSTEM_INFO fields.
//! Microsoft: minidumpapiset.h / winnt.h. No third-party code or dependencies.
use std::fmt;

pub const MAX_DUMP_BYTES: u64 = 2 * 1024 * 1024;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct DumpError(pub &'static str);

impl fmt::Display for DumpError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "malformed x64 minidump: {}", self.0)
    }
}
impl std::error::Error for DumpError {}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct PdbIdentity {
    pub guid: [u8; 16],
    pub age: u32,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct FaultReport {
    pub thread_id: u32,
    pub exception_code: u32,
    pub exception_flags: u32,
    pub exception_address: u64,
    pub exception_parameter0: Option<u64>,
    pub rip: u64,
    pub rsp: u64,
    pub module_name: String,
    pub module_base: u64,
    pub module_rva: u64,
    pub module_size: u32,
    pub module_timestamp: u32,
    pub pdb: Option<PdbIdentity>,
}

fn area(b: &[u8], off: usize, size: usize) -> Result<&[u8], DumpError> {
    let end = off.checked_add(size).ok_or(DumpError("range overflow"))?;
    b.get(off..end).ok_or(DumpError("truncated range"))
}
fn u32le(b: &[u8], off: usize) -> Result<u32, DumpError> {
    Ok(u32::from_le_bytes(
        area(b, off, 4)?.try_into().map_err(|_| DumpError("u32"))?,
    ))
}
fn u64le(b: &[u8], off: usize) -> Result<u64, DumpError> {
    Ok(u64::from_le_bytes(
        area(b, off, 8)?.try_into().map_err(|_| DumpError("u64"))?,
    ))
}
fn loc(b: &[u8], rva: u32, size: u32) -> Result<&[u8], DumpError> {
    area(b, rva as usize, size as usize)
}
fn basename(b: &[u8], name_rva: u32) -> Result<String, DumpError> {
    let start = name_rva as usize;
    let size = u32le(b, start)? as usize;
    if size == 0 || size > 2048 || !size.is_multiple_of(2) {
        return Err(DumpError("module name size"));
    }
    let wide = area(b, start + 4, size)?;
    let mut units = Vec::with_capacity(size / 2);
    for two in wide.as_chunks::<2>().0 {
        units.push(u16::from_le_bytes(*two));
    }
    let name = String::from_utf16(&units).map_err(|_| DumpError("module name utf16"))?;
    let filename = name.rsplit(['\\', '/']).next().unwrap_or("");
    if filename.is_empty()
        || filename.len() > 96
        || filename.starts_with('.')
        || !filename
            .bytes()
            .all(|c| c.is_ascii_alphanumeric() || matches!(c, b'.' | b'-' | b'_'))
    {
        return Err(DumpError("unsafe module basename"));
    }
    Ok(filename.to_ascii_lowercase())
}
fn codeview(b: &[u8], size: u32, rva: u32) -> Result<Option<PdbIdentity>, DumpError> {
    if size == 0 && rva == 0 {
        return Ok(None);
    }
    if !(24..=4096).contains(&size) {
        return Err(DumpError("codeview size"));
    }
    let bytes = loc(b, rva, size)?;
    if bytes.get(..4) != Some(b"RSDS".as_slice()) {
        return Err(DumpError("unsupported codeview signature"));
    }
    let guid = bytes[4..20]
        .try_into()
        .map_err(|_| DumpError("codeview guid"))?;
    let age = u32le(bytes, 20)?;
    if age == 0 {
        return Err(DumpError("codeview age"));
    }
    // The remainder is a private PDB path. Never parse or emit it.
    Ok(Some(PdbIdentity { guid, age }))
}

/// Read one x64 exception/context and resolve its exact containing dump module.
/// This is only structural inspection. No unwind, disassembly or symbol lookup.
pub fn parse_fault(b: &[u8]) -> Result<FaultReport, DumpError> {
    if b.len() < 32 || b.len() as u64 > MAX_DUMP_BYTES {
        return Err(DumpError("dump length"));
    }
    if b.get(..4) != Some(b"MDMP".as_slice()) || (u32le(b, 4)? & 0xffff) != 0xa793 {
        return Err(DumpError("dump magic/version"));
    }
    let count = u32le(b, 8)? as usize;
    if count == 0 || count > 128 {
        return Err(DumpError("stream count"));
    }
    let directory = u32le(b, 12)? as usize;
    area(
        b,
        directory,
        count
            .checked_mul(12)
            .ok_or(DumpError("stream table overflow"))?,
    )?;
    let (mut exception, mut modules, mut system) = (None, None, None);
    for i in 0..count {
        let off = directory + i * 12;
        let kind = u32le(b, off)?;
        let size = u32le(b, off + 4)?;
        let rva = u32le(b, off + 8)?;
        if kind == 0 && size == 0 && rva == 0 {
            continue;
        }
        loc(b, rva, size)?;
        let slot = match kind {
            6 => &mut exception,
            4 => &mut modules,
            7 => &mut system,
            _ => continue,
        };
        if slot.replace((rva, size)).is_some() {
            return Err(DumpError("duplicate required stream"));
        }
    }
    let (system_rva, system_len) = system.ok_or(DumpError("missing system stream"))?;
    // MINIDUMP_SYSTEM_INFO is 56 bytes (32-byte fixed header + 24-byte CPU_INFORMATION).
    // An architecture field alone is not a complete system information record.
    if system_len < 56 {
        return Err(DumpError("system stream short"));
    }
    let arch = u16::from_le_bytes(
        area(b, system_rva as usize, 2)?
            .try_into()
            .map_err(|_| DumpError("system arch"))?,
    );
    if arch != 9 {
        return Err(DumpError("not amd64"));
    }
    let (ex_rva, ex_len) = exception.ok_or(DumpError("missing exception stream"))?;
    if ex_len < 168 {
        return Err(DumpError("exception stream short"));
    }
    let ex = loc(b, ex_rva, ex_len)?;
    let thread_id = u32le(ex, 0)?;
    let exception_code = u32le(ex, 8)?;
    let exception_flags = u32le(ex, 12)?;
    let exception_address = u64le(ex, 24)?;
    let parameter_count = u32le(ex, 32)?;
    if parameter_count > 15 {
        return Err(DumpError("exception parameter count"));
    }
    let exception_parameter0 = if parameter_count == 0 {
        None
    } else {
        Some(u64le(ex, 40)?)
    };
    let ctx_size = u32le(ex, 160)?;
    let ctx_rva = u32le(ex, 164)?;
    if ctx_size != 1232 {
        return Err(DumpError("unsupported x64 context length"));
    }
    let ctx = loc(b, ctx_rva, ctx_size)?;
    if (u32le(ctx, 48)? & 0x0010_0001) != 0x0010_0001 {
        return Err(DumpError("missing amd64 control context"));
    }
    let rsp = u64le(ctx, 152)?;
    let rip = u64le(ctx, 248)?;
    if rip != exception_address {
        return Err(DumpError("exception and context RIP disagree"));
    }
    let (mod_rva, mod_len) = modules.ok_or(DumpError("missing module list"))?;
    let mods = loc(b, mod_rva, mod_len)?;
    let n = u32le(mods, 0)? as usize;
    if n == 0 || n > 256 || 4 + n * 108 > mods.len() {
        return Err(DumpError("module list bounds"));
    }
    let mut result = None;
    for i in 0..n {
        let off = 4 + i * 108;
        let module_base = u64le(mods, off)?;
        let module_size = u32le(mods, off + 8)?;
        let end = module_base
            .checked_add(module_size as u64)
            .ok_or(DumpError("module address overflow"))?;
        if module_size == 0 || !(module_base..end).contains(&exception_address) {
            continue;
        }
        if result.is_some() {
            return Err(DumpError("overlapping fault modules"));
        }
        let module_timestamp = u32le(mods, off + 16)?;
        let name_rva = u32le(mods, off + 20)?;
        let module_name = basename(b, name_rva)?;
        let cv_size = u32le(mods, off + 76)?;
        let cv_rva = u32le(mods, off + 80)?;
        let pdb = codeview(b, cv_size, cv_rva)?;
        result = Some(FaultReport {
            thread_id,
            exception_code,
            exception_flags,
            exception_address,
            exception_parameter0,
            rip,
            rsp,
            module_name,
            module_base,
            module_rva: exception_address - module_base,
            module_size,
            module_timestamp,
            pdb,
        });
    }
    result.ok_or(DumpError("fault address outside every module"))
}
