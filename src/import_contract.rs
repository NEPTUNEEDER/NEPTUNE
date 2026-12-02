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

/// Complete, streaming metadata audit on an unbound PE32+ image.
/// No symbols are retained or printed and no module is loaded. The result
/// is constructed ONLY after the underlying parser validates every thunk.
/// Lack of a first gap must never imply permission to enter title code.
pub fn audit_import_contracts<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
) -> Result<ImportContractAudit, InspectError> {
    Ok(audit_with_first_gap_name(reader, file_size)?.0)
}

// Capture the advisory host-name candidate during the same complete scan that
// classifies the first gap. The name is never returned to a public caller.
fn audit_with_first_gap_name<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
) -> Result<(ImportContractAudit, [u8; 256], usize, bool), InspectError> {
    let mut recognized_win32_u32_void = 0;
    let mut recognized_win32_bool_handle_bool = 0;
    let mut unresolved_named = 0;
    let mut unresolved_ordinal = 0;
    let mut first_gap = None;
    let mut first_gap_name = [0u8; 256];
    let mut first_gap_name_len = 0;
    let mut reviewed_source_module = false;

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
                    // R246 bounds names to 255 ASCII bytes before visitation.
                    first_gap_name[..bytes.len()].copy_from_slice(bytes);
                    first_gap_name_len = bytes.len();
                    reviewed_source_module = true;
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
    Ok((
        ImportContractAudit {
            symbols,
            recognized_win32_u32_void,
            recognized_win32_bool_handle_bool,
            unresolved_named,
            unresolved_ordinal,
            first_gap,
        },
        first_gap_name,
        first_gap_name_len,
        reviewed_source_module,
    ))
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
    // A complete validated parser pass supplies both gap and candidate name.
    // A later malformed thunk still prevents any observation from escaping.
    let (contract, name, name_len, reviewed_source_module) =
        audit_with_first_gap_name(reader, file_size)?;
    let kernel32_name_present = if reviewed_source_module {
        crate::host_export::kernel32_export_name_present(&name[..name_len])
            .map_err(InspectError::Io)?
    } else {
        false
    };
    Ok(FirstGapHostPresence {
        symbols: contract.symbols,
        first_gap: contract.first_gap,
        reviewed_source_module,
        kernel32_name_present,
    })
}
