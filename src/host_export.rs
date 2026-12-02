//! R249: strictly typed and explicitly allowlisted Win64 host export probe.
//! No guest input, no DLL search, no new DLL load, no arbitrary service dispatch.
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

use std::{ffi::c_void, io, ptr};

#[link(name = "kernel32")]
unsafe extern "system" {
    fn GetModuleHandleExW(flags: u32, module_name: *const u16, module: *mut *mut c_void) -> i32;
    fn GetProcAddress(module: *mut c_void, function_name: *const u8) -> *const c_void;
    fn FreeLibrary(module: *mut c_void) -> i32;
    fn LoadLibraryW(module_name: *const u16) -> *mut c_void;
    fn GetModuleFileNameW(module: *mut c_void, buffer: *mut u16, capacity: u32) -> u32;
    fn GetCurrentThreadId() -> u32;
}

// Exactly "kernel32.dll" UTF-16 with NUL; never derived from untrusted input.
const MODULE: [u16; 13] = [107, 101, 114, 110, 101, 108, 51, 50, 46, 100, 108, 108, 0];
const EXPORT: &[u8] = b"GetCurrentProcessId\0";
const EXPORT_THREAD: &[u8] = b"GetCurrentThreadId\0";
const EXPORT_CURRENT_PROCESS: &[u8] = b"GetCurrentProcess\0";
const EXPORT_PROCESS_ID: &[u8] = b"GetProcessId\0";
// Literal, public OS contract. Never derived from a PE import table.
const PROCESSTHREADS_APISET: [u16; 42] = [
    97, 112, 105, 45, 109, 115, 45, 119, 105, 110, 45, 99, 111, 114, 101, 45, 112, 114, 111, 99,
    101, 115, 115, 116, 104, 114, 101, 97, 100, 115, 45, 108, 49, 45, 49, 45, 50, 46, 100, 108,
    108, 0,
];

struct PinnedModule(*mut c_void);

impl PinnedModule {
    fn acquire() -> io::Result<Self> {
        let mut raw = ptr::null_mut();
        // SAFETY: fixed NUL-terminated module string and valid output pointer.
        // flags=0 obtains an incremented reference to an already loaded module.
        let found = unsafe { GetModuleHandleExW(0, MODULE.as_ptr(), &mut raw) };
        if found == 0 || raw.is_null() {
            return Err(io::Error::last_os_error());
        }
        Ok(Self(raw))
    }

    fn release(mut self) -> io::Result<()> {
        let raw = std::mem::replace(&mut self.0, ptr::null_mut());
        // SAFETY: acquired GetModuleHandleExW(0) reference; release exactly once.
        if unsafe { FreeLibrary(raw) } == 0 {
            return Err(io::Error::last_os_error());
        }
        Ok(())
    }
}

impl Drop for PinnedModule {
    fn drop(&mut self) {
        if !self.0.is_null() {
            // SAFETY: owned outstanding module reference on early-return paths.
            let _ = unsafe { FreeLibrary(self.0) };
            self.0 = ptr::null_mut();
        }
    }
}

/// R263: check name *existence* only in the already loaded kernel32 provider.
/// The untrusted name is never used as a code pointer, function signature,
/// module path, LoadLibrary argument or guest IAT binding. The module pin is
/// released even if GetProcAddress reports absence.
pub(crate) fn kernel32_export_name_present(name: &[u8]) -> io::Result<bool> {
    if name.is_empty() || name.len() >= 256 || !name.iter().all(|byte| (0x21..=0x7e).contains(byte))
    {
        return Err(io::Error::new(
            io::ErrorKind::InvalidInput,
            "R263_UNSAFE_EXPORT_NAME",
        ));
    }
    let mut terminated = [0u8; 256];
    terminated[..name.len()].copy_from_slice(name);
    let pin = PinnedModule::acquire()?;
    // SAFETY: pinned kernel32 and bounded, printable, NUL-terminated ASCII.
    // The resulting pointer is compared with null and NEVER dereferenced.
    let present = !unsafe { GetProcAddress(pin.0, terminated.as_ptr()) }.is_null();
    pin.release()?;
    Ok(present)
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub(crate) struct ApiSetNameObservation {
    pub provider_mapped: bool,
    pub provider_is_kernel32: bool,
    pub host_export_present: bool,
}

/// R264: ask the host Windows loader to resolve exactly one literal public
/// API-set. Export names come from the bounded PE reader, never DLL paths.
/// No guest import is bound and GetProcAddress results are NEVER invoked.
pub(crate) fn probe_fixed_public_apiset_name(
    name: &[u8],
    version: crate::import_contract::FixedProcessThreadsApiSet,
) -> io::Result<ApiSetNameObservation> {
    if name.is_empty() || name.len() >= 256 || !name.iter().all(|byte| (0x21..=0x7e).contains(byte))
    {
        return Err(io::Error::new(
            io::ErrorKind::InvalidInput,
            "R264_UNSAFE_EXPORT_NAME",
        ));
    }
    let mut terminated = [0u8; 256];
    terminated[..name.len()].copy_from_slice(name);
    // Only two exact, public API-set contract versions. Do not use an
    // arbitrary version, guest DLL string or OS wildcard version fallback.
    const _: () = assert!(PROCESSTHREADS_APISET[36] == b'2' as u16);
    let mut fixed_contract = PROCESSTHREADS_APISET;
    if matches!(
        version,
        crate::import_contract::FixedProcessThreadsApiSet::V110
    ) {
        fixed_contract[36] = u16::from(b'0');
    }
    // SAFETY: fixed NUL-terminated public API-set contract, no guest path.
    let raw = unsafe { LoadLibraryW(fixed_contract.as_ptr()) };
    if raw.is_null() {
        return Ok(ApiSetNameObservation::default());
    }
    // LoadLibrary increments an owned reference. The established RAII guard
    // frees it on error/early exit, or on explicit release below.
    let pin = PinnedModule(raw);
    let mut path = [0u16; 260];
    // SAFETY: pinned module and writable UTF-16 buffer with exact capacity.
    let len = unsafe { GetModuleFileNameW(pin.0, path.as_mut_ptr(), path.len() as u32) };
    if len == 0 {
        return Err(io::Error::last_os_error());
    }
    if len as usize >= path.len() {
        return Err(io::Error::other("R264_TRUNCATED_HOST_MODULE_NAME"));
    }
    let path_text = String::from_utf16_lossy(&path[..len as usize]);
    let provider_is_kernel32 = path_text
        .rsplit(['\\', '/'])
        .next()
        .is_some_and(|base| base.eq_ignore_ascii_case("kernel32.dll"));
    // SAFETY: bounded printable ASCII NUL-terminated export name.
    // Pointer presence only: no call, no signature inference, no IAT write.
    let host_export_present = !unsafe { GetProcAddress(pin.0, terminated.as_ptr()) }.is_null();
    pin.release()?;
    Ok(ApiSetNameObservation {
        provider_mapped: true,
        provider_is_kernel32,
        host_export_present,
    })
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct HostExportObservation {
    pub process_id: u32,
    pub module_pinned: bool,
    pub module_released: bool,
}

/// Resolve and call the one reviewed Win32 export with the exact Win64
/// prototype: DWORD WINAPI GetCurrentProcessId(void).
///
/// This is host API probing, not an Xbox service implementation.
/// No LoadLibrary, no title DLL paths and no invented function signatures.
pub fn probe_host_export(
    module: &str,
    export: &str,
    signature: &str,
) -> io::Result<HostExportObservation> {
    if module != "kernel32.dll" || export != "GetCurrentProcessId" || signature != "u32-void" {
        return Err(io::Error::new(
            io::ErrorKind::PermissionDenied,
            "R249_UNSUPPORTED_HOST_EXPORT_NO_BIND",
        ));
    }

    let pin = PinnedModule::acquire()?;
    // SAFETY: pinned already loaded kernel32 module and fixed ASCII NUL name.
    let raw = unsafe { GetProcAddress(pin.0, EXPORT.as_ptr()) };
    if raw.is_null() {
        return Err(io::Error::last_os_error());
    }
    type ProcessIdFn = unsafe extern "system" fn() -> u32;
    // SAFETY: requested and allowlisted export is GetCurrentProcessId,
    // with the documented Win64 WINAPI no-argument u32 prototype.
    let process_id_fn: ProcessIdFn = unsafe { std::mem::transmute(raw) };
    // SAFETY: module reference remains pinned until after this invocation.
    let process_id = unsafe { process_id_fn() };
    pin.release()?;
    if process_id != std::process::id() {
        return Err(io::Error::other("R249_HOST_EXPORT_PID_MISMATCH"));
    }
    Ok(HostExportObservation {
        process_id,
        module_pinned: true,
        module_released: true,
    })
}

/// Run only the byte-verified R250 synthetic PE32+ caller through the real
/// pinned Win32 GetCurrentProcessId export. It is NOT an Xbox host service.
/// Unknown guest bytes are rejected before any native export lookup.
pub fn run_verified_win32_import_pe(
    source: &[u8],
) -> io::Result<crate::native_entry::SyntheticImportObservation> {
    if !crate::native_entry::r250_win32_image_matches(source) {
        return Err(io::Error::new(
            io::ErrorKind::PermissionDenied,
            "R250_UNREVIEWED_IMPORT_NO_EXECUTION",
        ));
    }
    let pin = PinnedModule::acquire()?;
    // SAFETY: an exact allowlisted NUL name in an already pinned module.
    let address = unsafe { GetProcAddress(pin.0, EXPORT.as_ptr()) };
    if address.is_null() {
        return Err(io::Error::last_os_error());
    }
    // Keep the module pinned for the entire indirect machine-code call.
    // No function-pointer cast to an inferred Xbox or guest signature.
    let observation = crate::native_entry::run_verified_synthetic_win32_import_pe(source, address)?;
    pin.release()?;
    if observation.value != std::process::id() {
        return Err(io::Error::other("R250_WIN32_IAT_PID_MISMATCH"));
    }
    Ok(observation)
}

/// R251 pins one already loaded kernel32 module for two reviewed
/// Win64 exports. The guest entry is original synthetic code only.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct DualWin32Observation {
    pub process_id: u32,
    pub thread_id: u32,
    pub call: crate::native_entry::SyntheticImportObservation,
}

pub fn run_verified_two_win32_import_pe(source: &[u8]) -> io::Result<DualWin32Observation> {
    run_fixed_two_win32_imports(source, false)
}

/// R259: map one exact public API-set contract to pinned already-loaded
/// kernel32 providers. No API-set discovery, guest-supplied DLL lookup, or
/// arbitrary executable image is admitted.
pub fn run_verified_two_apiset_win32_import_pe(source: &[u8]) -> io::Result<DualWin32Observation> {
    run_fixed_two_win32_imports(source, true)
}

/// R290: the original fixed PE caller forwards a full Win64 HANDLE from
/// GetCurrentProcess to GetProcessId. The process-local pseudo handle is
/// consumed while its provider is pinned and never closed or persisted.
pub fn run_verified_process_handle_roundtrip_pe(
    source: &[u8],
) -> io::Result<crate::native_entry::SyntheticImportObservation> {
    if !crate::native_entry::r290_process_handle_image_matches(source) {
        return Err(io::Error::new(
            io::ErrorKind::PermissionDenied,
            "R290_UNREVIEWED_PROCESS_HANDLE_IMAGE_NO_EXECUTION",
        ));
    }
    let pin = PinnedModule::acquire()?;
    // SAFETY: both names are fixed public exports in one pinned provider.
    let current_process = unsafe { GetProcAddress(pin.0, EXPORT_CURRENT_PROCESS.as_ptr()) };
    let process_id = unsafe { GetProcAddress(pin.0, EXPORT_PROCESS_ID.as_ptr()) };
    if current_process.is_null() || process_id.is_null() {
        return Err(io::Error::other("R290_INCOMPLETE_PROVIDER_NO_BIND"));
    }
    let call = crate::native_entry::run_verified_synthetic_process_handle_pe(
        source,
        current_process,
        process_id,
    )?;
    pin.release()?;
    if call.value == 0 || call.value != std::process::id() || call.bound_slots != 2 {
        return Err(io::Error::other("R290_PROCESS_HANDLE_ROUNDTRIP_MISMATCH"));
    }
    Ok(call)
}

fn run_fixed_two_win32_imports(
    source: &[u8],
    api_set_guest: bool,
) -> io::Result<DualWin32Observation> {
    // Reject the complete unregistered image before touching any provider.
    let registered = if api_set_guest {
        crate::native_entry::r259_api_set_image_matches(source)
    } else {
        crate::native_entry::r251_two_win32_image_matches(source)
    };
    if !registered {
        return Err(io::Error::new(
            io::ErrorKind::PermissionDenied,
            if api_set_guest {
                "R259_UNREVIEWED_APISET_IMPORT_NO_EXECUTION"
            } else {
                "R251_UNREVIEWED_IMPORT_NO_EXECUTION"
            },
        ));
    }
    let pin = PinnedModule::acquire()?;
    // SAFETY: literal NUL-terminated Win32 API names in a pinned OS module.
    let pid_ptr = unsafe { GetProcAddress(pin.0, EXPORT.as_ptr()) };
    let tid_ptr = unsafe { GetProcAddress(pin.0, EXPORT_THREAD.as_ptr()) };
    if pid_ptr.is_null() || tid_ptr.is_null() {
        return Err(io::Error::other("R251_INCOMPLETE_PROVIDER_NO_BIND"));
    }
    // Both exports resolve before any guest IAT write or RX transition.
    // Module ownership outlives the calls and the private allocation.
    let call = if api_set_guest {
        crate::native_entry::run_verified_synthetic_two_apiset_win32_import_pe(
            source, pid_ptr, tid_ptr,
        )?
    } else {
        crate::native_entry::run_verified_synthetic_two_win32_import_pe(source, pid_ptr, tid_ptr)?
    };
    let process_id = std::process::id();
    // SAFETY: fixed published WINAPI DWORD(void) signature.
    let thread_id = unsafe { GetCurrentThreadId() };
    pin.release()?;
    if thread_id == 0 || call.bound_slots != 2 || call.value != process_id.wrapping_add(thread_id) {
        return Err(io::Error::other("R251_TWO_WIN32_CALL_ORACLE_MISMATCH"));
    }
    Ok(DualWin32Observation {
        process_id,
        thread_id,
        call,
    })
}
