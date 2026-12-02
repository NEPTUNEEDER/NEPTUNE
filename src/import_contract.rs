//! R253: bounded read-only PE32+ import prototype classification.
//! This is NOT guest import resolution, an Xbox service implementation, or
//! permission to execute image code. A recognized Win32 prototype is not bound.
use crate::{
    import_scan::{
        ImportIdentity, ImportSymbolCounts, reviewed_u32_void_contract, reviewed_u32_void_module,
        scan_import_symbols_with,
    },
    reader::InspectError,
};
use std::io::{Read, Seek};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum GapReason {
    UnsupportedModule,
    UnsupportedName,
    UnsupportedOrdinal,
}
impl GapReason {
    pub const fn label(self) -> &'static str {
        match self {
            Self::UnsupportedModule => "unsupported-module",
            Self::UnsupportedName => "unsupported-name",
            Self::UnsupportedOrdinal => "unsupported-ordinal",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct FirstContractGap {
    pub module_index: usize,
    pub thunk_index: usize,
    pub reason: GapReason,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ImportContractAudit {
    pub symbols: ImportSymbolCounts,
    // Two R253 Win64 DWORD(void) prototypes plus one R256 BOOL(HANDLE,BOOL).
    // Prototype recognition is NOT guest binding or executable admission.
    pub recognized_win32_u32_void: usize,
    // R256: BOOL WINAPI(HANDLE, BOOL), prototype only; never bind or call.
    pub recognized_win32_bool_handle_bool: usize,
    pub unresolved_named: usize,
    pub unresolved_ordinal: usize,
    pub first_gap: Option<FirstContractGap>,
}

// Only these two exact PUBLIC API-set contract versions are admitted for
// host-loader metadata observation. No wildcard version or guest DLL paths.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum FixedProcessThreadsApiSet {
    V110,
    V112,
}

/// Complete, streaming metadata audit on an unbound PE32+ image.
/// No symbols are retained or printed and no module is loaded. The result
/// is constructed ONLY after the underlying parser validates every thunk.
/// Lack of a first gap must never imply permission to enter title code.
pub fn audit_import_contracts<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
) -> Result<ImportContractAudit, InspectError> {
    Ok(audit_with_first_gap_name(reader, file_size)?.audit)
}

// One bounded import pass binds the gap coordinate, module class and bounded
// symbol bytes to the same complete validated observation. Private only.
struct FirstGapNameSnapshot {
    audit: ImportContractAudit,
    name: [u8; 256],
    name_len: usize,
    reviewed_source_module: bool,
    fixed_version: Option<FixedProcessThreadsApiSet>,
}

fn audit_with_first_gap_name<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
) -> Result<FirstGapNameSnapshot, InspectError> {
    let mut first_gap_name = [0u8; 256];
    let mut first_gap_name_len = 0usize;
    let mut reviewed_source_module = false;
    let mut first_gap_fixed_apiset = None;
    let mut recognized_win32_u32_void = 0;
    let mut recognized_win32_bool_handle_bool = 0;
    let mut unresolved_named = 0;
    let mut unresolved_ordinal = 0;
    let mut first_gap = None;

    let symbols = scan_import_symbols_with(
        reader,
        file_size,
        |module_index, thunk_index, module, identity| {
            let reviewed_id_module = reviewed_u32_void_module(module);
            let process_threads_api_set =
                module.eq_ignore_ascii_case("api-ms-win-core-processthreads-l1-1-2.dll");
            let gap_reason = match identity {
                ImportIdentity::Name(name) if reviewed_u32_void_contract(module, name) => {
                    recognized_win32_u32_void += 1;
                    None
                }
                ImportIdentity::Name("SetProcessPriorityBoost") if process_threads_api_set => {
                    // Public Win32 BOOL WINAPI(HANDLE, BOOL) prototype, not
                    // Xbox service resolution or permission to alter process state.
                    recognized_win32_bool_handle_bool += 1;
                    None
                }
                ImportIdentity::Name(_) if !reviewed_id_module && !process_threads_api_set => {
                    unresolved_named += 1;
                    Some(GapReason::UnsupportedModule)
                }
                ImportIdentity::Name(_) => {
                    unresolved_named += 1;
                    Some(GapReason::UnsupportedName)
                }
                ImportIdentity::Ordinal(_) => {
                    unresolved_ordinal += 1;
                    Some(GapReason::UnsupportedOrdinal)
                }
            };
            if first_gap.is_none()
                && let Some(reason) = gap_reason
            {
                if let ImportIdentity::Name(export) = identity
                    && (reviewed_id_module || process_threads_api_set)
                {
                    let bytes = export.as_bytes();
                    // The existing parser rejects names over 255 ASCII bytes.
                    first_gap_name[..bytes.len()].copy_from_slice(bytes);
                    first_gap_name_len = bytes.len();
                    reviewed_source_module = true;
                    first_gap_fixed_apiset = if module
                        .eq_ignore_ascii_case("api-ms-win-core-processthreads-l1-1-0.dll")
                    {
                        Some(FixedProcessThreadsApiSet::V110)
                    } else if process_threads_api_set {
                        Some(FixedProcessThreadsApiSet::V112)
                    } else {
                        None
                    };
                }
                first_gap = Some(FirstContractGap {
                    module_index,
                    thunk_index,
                    reason,
                });
            }
        },
    )?;

    debug_assert_eq!(
        recognized_win32_u32_void
            + recognized_win32_bool_handle_bool
            + unresolved_named
            + unresolved_ordinal,
        symbols.named + symbols.ordinal
    );
    Ok(FirstGapNameSnapshot {
        audit: ImportContractAudit {
            symbols,
            recognized_win32_u32_void,
            recognized_win32_bool_handle_bool,
            unresolved_named,
            unresolved_ordinal,
            first_gap,
        },
        name: first_gap_name,
        name_len: first_gap_name_len,
        reviewed_source_module,
        fixed_version: first_gap_fixed_apiset,
    })
}

#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct FirstGapApiSetObservation {
    pub first_gap: Option<FirstContractGap>,
    pub reviewed_apiset: bool,
    pub host_provider_mapped: bool,
    pub provider_is_kernel32: bool,
    pub host_export_present: bool,
}

/// R264 first-gap probe. The public API-set contract is fixed at compile
/// time; guest DLL names are never passed to the OS loader. The existing
/// bounded parser must validate *all* imports before reporting anything.
#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
pub fn probe_first_gap_apiset<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
) -> Result<FirstGapApiSetObservation, InspectError> {
    let snapshot = audit_with_first_gap_name(reader, file_size)?;
    let host = if let Some(version) = snapshot.fixed_version {
        crate::host_export::probe_fixed_public_apiset_name(
            &snapshot.name[..snapshot.name_len],
            version,
        )
        .map_err(InspectError::Io)?
    } else {
        Default::default()
    };
    Ok(FirstGapApiSetObservation {
        first_gap: snapshot.audit.first_gap,
        reviewed_apiset: snapshot.fixed_version.is_some(),
        host_provider_mapped: host.provider_mapped,
        provider_is_kernel32: host.provider_is_kernel32,
        host_export_present: host.host_export_present,
    })
}

/// R263 owner-only advisory. The host may expose an export with this name,
/// but the guest API-set may select another provider, and even an address hit
/// does NOT establish the prototype, effects, ownership or title boot.
#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct FirstGapHostPresence {
    pub symbols: ImportSymbolCounts,
    pub first_gap: Option<FirstContractGap>,
    pub reviewed_source_module: bool,
    pub kernel32_name_present: bool,
}

#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
pub fn probe_first_gap_host_presence<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
) -> Result<FirstGapHostPresence, InspectError> {
    // The name, module eligibility and gap coordinate are captured together
    // in the ONE complete validated import pass. No second symbol read.
    let snapshot = audit_with_first_gap_name(reader, file_size)?;
    let kernel32_name_present = if snapshot.reviewed_source_module {
        crate::host_export::kernel32_export_name_present(&snapshot.name[..snapshot.name_len])
            .map_err(InspectError::Io)?
    } else {
        false
    };
    Ok(FirstGapHostPresence {
        symbols: snapshot.audit.symbols,
        first_gap: snapshot.audit.first_gap,
        reviewed_source_module: snapshot.reviewed_source_module,
        kernel32_name_present,
    })
}
