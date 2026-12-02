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

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum ImportModuleFamily {
    #[default]
    UnclassifiedEmpty,
    SharedWindowsCandidate,
    ConsoleHleCandidate,
    Other,
}

/// R284 read-only classification from public module names. A candidate is
/// never a validated ABI, permitted host pass-through or IAT binding.
fn import_module_family(module: &str) -> ImportModuleFamily {
    const SHARED_WINDOWS: &[&str] = &[
        "kernel32.dll",
        "kernelbase.dll",
        "ntdll.dll",
        "ucrtbase.dll",
        "advapi32.dll",
        "ws2_32.dll",
    ];
    const CONSOLE_HLE: &[&str] = &["xgameruntime.dll", "xmem.dll", "d3d12_xs.dll"];
    let windows_api_set = module
        .get(.."api-ms-win-core-".len())
        .is_some_and(|prefix| prefix.eq_ignore_ascii_case("api-ms-win-core-"));
    if windows_api_set
        || SHARED_WINDOWS
            .iter()
            .any(|name| module.eq_ignore_ascii_case(name))
    {
        ImportModuleFamily::SharedWindowsCandidate
    } else if CONSOLE_HLE
        .iter()
        .any(|name| module.eq_ignore_ascii_case(name))
    {
        ImportModuleFamily::ConsoleHleCandidate
    } else {
        ImportModuleFamily::Other
    }
}

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct ModuleContractCoverage {
    pub family: ImportModuleFamily,
    pub named: usize,
    pub ordinal: usize,
    pub reviewed: usize,
    pub unresolved_named: usize,
    pub unresolved_ordinal: usize,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ImportContractAudit {
    pub symbols: ImportSymbolCounts,
    /// R283 bounded, redacted per-module counters; max 256 descriptors.
    /// No import names or game-derived material retained in this report.
    pub module_coverage: Vec<ModuleContractCoverage>,
    // R253/R256/R280 public Win64 prototype classification only.
    // Recognition is NOT guest binding or executable admission.
    pub recognized_win32_u32_void: usize,
    // R256: BOOL WINAPI(HANDLE, BOOL), prototype only; never bind or call.
    pub recognized_win32_bool_handle_bool: usize,
    // R280: HANDLE WINAPI(CreateThread six args), metadata only.
    // The signature does NOT grant guest IAT binding or thread execution.
    pub recognized_win32_create_thread: usize,
    // R289: HANDLE WINAPI(void), a process-local pseudo handle. Metadata only.
    pub recognized_win32_handle_void: usize,
    // R296: DWORD WINAPI GetProcessId(HANDLE), kernel32 only, metadata only.
    pub recognized_win32_u32_handle: usize,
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
    audit_import_contracts_with(reader, file_size, |_, _| {})
}

/// One validated full scan; optional first-gap visitor borrows the symbol
/// only during the callback. No second inspection of a mutable source.
fn audit_import_contracts_with<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
    mut first_unreviewed: impl FnMut(&str, ImportIdentity<'_>),
) -> Result<ImportContractAudit, InspectError> {
    let mut recognized_win32_u32_void = 0;
    let mut recognized_win32_bool_handle_bool = 0;
    let mut recognized_win32_create_thread = 0;
    let mut recognized_win32_handle_void = 0;
    let mut recognized_win32_u32_handle = 0;
    let mut unresolved_named = 0;
    let mut unresolved_ordinal = 0;
    let mut first_gap = None;
    // The existing PE scanner caps descriptors at 256. Grow only as needed.
    let mut module_coverage = Vec::<ModuleContractCoverage>::new();

    let symbols = scan_import_symbols_with(
        reader,
        file_size,
        |module_index, thunk_index, module, identity| {
            if module_coverage.len() <= module_index {
                module_coverage.resize(module_index + 1, ModuleContractCoverage::default());
            }
            if module_coverage[module_index].family == ImportModuleFamily::UnclassifiedEmpty {
                module_coverage[module_index].family = import_module_family(module);
            }
            match identity {
                ImportIdentity::Name(_) => module_coverage[module_index].named += 1,
                ImportIdentity::Ordinal(_) => module_coverage[module_index].ordinal += 1,
            }
            let reviewed_id_module = reviewed_u32_void_module(module);
            let kernel32_module = module.eq_ignore_ascii_case("kernel32.dll");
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
                ImportIdentity::Name("CreateThread") if reviewed_id_module => {
                    // Exact public Win32 six-argument prototype. No callback
                    // ownership, guest ABI, thread creation or IAT binding.
                    recognized_win32_create_thread += 1;
                    None
                }
                ImportIdentity::Name("GetCurrentProcess") if reviewed_id_module => {
                    // Pointer-width pseudo handle, not a DWORD ID. No guest
                    // handle table, IAT binding or title call is implied.
                    recognized_win32_handle_void += 1;
                    None
                }
                ImportIdentity::Name("GetProcessId") if kernel32_module => {
                    // DWORD WINAPI(HANDLE), not DWORD(void). R290 proves only
                    // one reviewed synthetic host call; no guest IAT is bound.
                    recognized_win32_u32_handle += 1;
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
            match gap_reason {
                None => module_coverage[module_index].reviewed += 1,
                Some(GapReason::UnsupportedOrdinal) => {
                    module_coverage[module_index].unresolved_ordinal += 1;
                }
                Some(_) => module_coverage[module_index].unresolved_named += 1,
            }
            if first_gap.is_none()
                && let Some(reason) = gap_reason
            {
                first_unreviewed(module, identity);
                first_gap = Some(FirstContractGap {
                    module_index,
                    thunk_index,
                    reason,
                });
            }
        },
    )?;
    // Empty descriptor tables still count as modules in the validated scan.
    module_coverage.resize(symbols.modules, ModuleContractCoverage::default());
    debug_assert_eq!(
        module_coverage.iter().map(|m| m.named).sum::<usize>(),
        symbols.named
    );
    debug_assert_eq!(
        module_coverage.iter().map(|m| m.ordinal).sum::<usize>(),
        symbols.ordinal
    );
    debug_assert_eq!(
        module_coverage.iter().map(|m| m.reviewed).sum::<usize>(),
        recognized_win32_u32_void
            + recognized_win32_bool_handle_bool
            + recognized_win32_create_thread
            + recognized_win32_handle_void
            + recognized_win32_u32_handle
    );

    debug_assert_eq!(
        recognized_win32_u32_void
            + recognized_win32_bool_handle_bool
            + recognized_win32_create_thread
            + recognized_win32_handle_void
            + recognized_win32_u32_handle
            + unresolved_named
            + unresolved_ordinal,
        symbols.named + symbols.ordinal
    );
    Ok(ImportContractAudit {
        symbols,
        module_coverage,
        recognized_win32_u32_void,
        recognized_win32_bool_handle_bool,
        recognized_win32_create_thread,
        recognized_win32_handle_void,
        recognized_win32_u32_handle,
        unresolved_named,
        unresolved_ordinal,
        first_gap,
    })
}

// Only these TWO exact public Win32 API-set versions are admitted for the
// owner host-loader observation. Not a wildcard or Xbox ABI declaration.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum FixedProcessThreadsApiSet {
    V110,
    V112,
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

/// R264 uses the team's existing R264 single-pass first-gap callback.
/// Guest DLL paths are never supplied to LoadLibrary. One validated scan
/// returns the exact first-gap name and fixed public API-set version.
#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
pub fn probe_first_gap_apiset<R: Read + Seek>(
    reader: &mut R,
    file_size: u64,
) -> Result<FirstGapApiSetObservation, InspectError> {
    let mut name = [0u8; 256];
    let mut name_len = 0usize;
    let mut fixed_version = None;
    let audit = audit_import_contracts_with(reader, file_size, |module, identity| {
        if let ImportIdentity::Name(export) = identity {
            let candidate =
                if module.eq_ignore_ascii_case("api-ms-win-core-processthreads-l1-1-0.dll") {
                    Some(FixedProcessThreadsApiSet::V110)
                } else if module.eq_ignore_ascii_case("api-ms-win-core-processthreads-l1-1-2.dll") {
                    Some(FixedProcessThreadsApiSet::V112)
                } else {
                    None
                };
            if candidate.is_some() {
                let bytes = export.as_bytes();
                // Shared R246 reader already bounds each name to 255 ASCII.
                name[..bytes.len()].copy_from_slice(bytes);
                name_len = bytes.len();
                fixed_version = candidate;
            }
        }
    })?;
    let host = if let Some(version) = fixed_version {
        crate::host_export::probe_fixed_public_apiset_name(&name[..name_len], version)
            .map_err(InspectError::Io)?
    } else {
        Default::default()
    };
    Ok(FirstGapApiSetObservation {
        first_gap: audit.first_gap,
        reviewed_apiset: fixed_version.is_some(),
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
    // Reuse the one bounded validated scanner and only one import-table
    // observation. A second scan can see changed names with equal counts.
    // Do not publish a positive advisory until the entire scan succeeds.
    let mut name = [0u8; 256];
    let mut name_len = 0;
    let mut reviewed_source_module = false;
    let contract = audit_import_contracts_with(reader, file_size, |module, identity| {
        if let ImportIdentity::Name(export) = identity
            && (reviewed_u32_void_module(module)
                || module.eq_ignore_ascii_case("api-ms-win-core-processthreads-l1-1-2.dll"))
        {
            reviewed_source_module = true;
            let bytes = export.as_bytes();
            // The common R246 parser bounds symbol names to <= 255 ASCII.
            name[..bytes.len()].copy_from_slice(bytes);
            name_len = bytes.len();
        }
    })?;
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
