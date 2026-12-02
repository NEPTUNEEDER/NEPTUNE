//! R266: host-only public Win32 CreateThread six-parameter ABI and ownership oracle.
//! Own process, owned callback, fixed flags, no guest IAT, title, DLL lookup or Xbox ABI.
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

use std::{
    ffi::c_void,
    io,
    ptr::{self, NonNull},
    sync::{
        Arc,
        atomic::{AtomicU32, Ordering},
    },
};

pub const CREATE_SUSPENDED: u32 = 0x0000_0004;
pub const WAIT_TIMEOUT: u32 = 0x0000_0102;
const WAIT_OBJECT_0: u32 = 0;
const FINITE_WAIT_MS: u32 = 5_000;
const OWNED_STACK_COMMIT: usize = 0x1_0000;

#[link(name = "kernel32")]
unsafe extern "system" {
    fn CreateThread(
        attributes: *const c_void,
        stack_size: usize,
        start: Option<extern "system" fn(*mut c_void) -> u32>,
        parameter: *mut c_void,
        flags: u32,
        thread_id: *mut u32,
    ) -> *mut c_void;
    fn ResumeThread(thread: *mut c_void) -> u32;
    fn WaitForSingleObject(handle: *mut c_void, millis: u32) -> u32;
    fn GetExitCodeThread(thread: *mut c_void, exit_code: *mut u32) -> i32;
    fn CloseHandle(handle: *mut c_void) -> i32;
    fn GetCurrentThreadId() -> u32;
}

struct ThreadState {
    input: u32,
    calls: AtomicU32,
    worker_thread_id: AtomicU32,
}

extern "system" fn owned_entry(parameter: *mut c_void) -> u32 {
    // SAFETY: only this fixed entry is passed to CreateThread and parameter
    // is Arc::into_raw(Arc::clone(&state)), transferred once to the worker.
    let state = unsafe { Arc::from_raw(parameter.cast::<ThreadState>()) };
    // SAFETY: GetCurrentThreadId has no arguments or borrowed resources.
    let tid = unsafe { GetCurrentThreadId() };
    state.worker_thread_id.store(tid, Ordering::SeqCst);
    state.calls.fetch_add(1, Ordering::SeqCst);
    state.input.rotate_left(7) ^ 0x59a6_d20f
}

struct OwnedHandle {
    raw: NonNull<c_void>,
    closed: bool,
}
impl OwnedHandle {
    fn new(raw: *mut c_void) -> Option<Self> {
        Some(Self {
            raw: NonNull::new(raw)?,
            closed: false,
        })
    }
    fn close(mut self) -> io::Result<()> {
        // SAFETY: the exact handle returned by successful CreateThread.
        if unsafe { CloseHandle(self.raw.as_ptr()) } == 0 {
            return Err(io::Error::last_os_error());
        }
        self.closed = true;
        Ok(())
    }
}
impl Drop for OwnedHandle {
    fn drop(&mut self) {
        if !self.closed {
            // SAFETY: best-effort cleanup of our one owned thread handle.
            let _ = unsafe { CloseHandle(self.raw.as_ptr()) };
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ThreadObservation {
    pub input: u32,
    pub exit_code: u32,
    pub parent_thread_id: u32,
    pub published_thread_id: u32,
    pub callback_thread_id: u32,
    pub pre_resume_wait: u32,
    pub pre_resume_count: u32,
    pub resume_prior_count: u32,
    pub final_count: u32,
    pub handle_closed: bool,
}

/// Probe the six documented Win64 CreateThread arguments on a real host.
/// The ONLY admitted flags select CREATE_SUSPENDED: no free-form host actions.
/// A failed post-create observation is never advertised as a successful thread.
/// The worker owns an Arc reference so timeout/error paths cannot free its data
/// while the worker might still be scheduled.
pub fn run_owned_create_thread_probe(input: u32, flags: u32) -> io::Result<ThreadObservation> {
    if flags != CREATE_SUSPENDED {
        return Err(io::Error::new(
            io::ErrorKind::PermissionDenied,
            "R266_UNREVIEWED_FLAGS_NO_THREAD",
        ));
    }
    let state = Arc::new(ThreadState {
        input,
        calls: AtomicU32::new(0),
        worker_thread_id: AtomicU32::new(0),
    });
    // SAFETY: no caller pointer is used by the child. This owned Arc reference
    // is either reclaimed on failed creation or consumed once by owned_entry.
    let worker_raw = Arc::into_raw(Arc::clone(&state));
    let mut published_id = 0u32;
    // SAFETY: all six arguments follow the documented Win64 prototype:
    // null security attrs, fixed 64KiB stack commit, fixed callback,
    // owned Arc pointer, suspended flag, writable caller-owned DWORD.
    let raw = unsafe {
        CreateThread(
            ptr::null(),
            OWNED_STACK_COMMIT,
            Some(owned_entry),
            worker_raw.cast_mut().cast::<c_void>(),
            flags,
            &mut published_id,
        )
    };
    let Some(thread) = OwnedHandle::new(raw) else {
        // Preserve GetLastError before reclaiming the unused Arc reference.
        let error = io::Error::last_os_error();
        // SAFETY: CREATE_SUSPENDED never dispatches callback on failed creation.
        unsafe { drop(Arc::from_raw(worker_raw)) };
        return Err(error);
    };
    // SAFETY: owned live thread handle; zero timeout cannot block.
    let before_wait = unsafe { WaitForSingleObject(thread.raw.as_ptr(), 0) };
    let before_count = state.calls.load(Ordering::SeqCst);
    // Always resume before processing observation errors, so no normal path
    // abandons an intentionally suspended thread.
    let resume_prior = unsafe { ResumeThread(thread.raw.as_ptr()) };
    if resume_prior == u32::MAX {
        return Err(io::Error::last_os_error());
    }
    // SAFETY: the handle remains open during a bounded wait.
    let waited = unsafe { WaitForSingleObject(thread.raw.as_ptr(), FINITE_WAIT_MS) };
    if waited != WAIT_OBJECT_0 {
        return Err(io::Error::other("R266_THREAD_WAIT_INCOMPLETE"));
    }
    let mut exit_code = 0u32;
    // SAFETY: signaled owned handle and writable DWORD result.
    if unsafe { GetExitCodeThread(thread.raw.as_ptr(), &mut exit_code) } == 0 {
        return Err(io::Error::last_os_error());
    }
    let callback_id = state.worker_thread_id.load(Ordering::SeqCst);
    let calls = state.calls.load(Ordering::SeqCst);
    // SAFETY: GetCurrentThreadId reads only the calling thread identity.
    let parent_id = unsafe { GetCurrentThreadId() };
    thread.close()?;
    if before_wait != WAIT_TIMEOUT
        || before_count != 0
        || resume_prior != 1
        || calls != 1
        || published_id == 0
        || callback_id != published_id
        || parent_id == callback_id
        || exit_code != (input.rotate_left(7) ^ 0x59a6_d20f)
    {
        return Err(io::Error::other("R266_HOST_ABI_FIRST_DIFFERENCE"));
    }
    Ok(ThreadObservation {
        input,
        exit_code,
        parent_thread_id: parent_id,
        published_thread_id: published_id,
        callback_thread_id: callback_id,
        pre_resume_wait: before_wait,
        pre_resume_count: before_count,
        resume_prior_count: resume_prior,
        final_count: calls,
        handle_closed: true,
    })
}
