//! R230 fixed native leaves, R233 byte-verified mapped PE leaf, and R234
//! original synthetic PE Win64 indirect import callback. Not a game loader.
//!
//! Executable bytes are independently authored, byte-verified and fixed.
//! No unknown PE code, Xbox services, DLL lookup, guest TLS or exceptions.
//! The R234 caller restores RSP and changes only volatile registers.
//!
//! W^X: VirtualAlloc(RW) -> copy/bind private IAT -> VirtualProtect(code RX)
//! -> FlushInstructionCache -> Win64 call -> VirtualFree(MEM_RELEASE).
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

use std::{
    ffi::c_void,
    io,
    mem::{MaybeUninit, size_of},
    ptr::{self, NonNull},
};

pub const PAGE_READWRITE: u32 = 0x04;
pub const PAGE_EXECUTE_READ: u32 = 0x20;
const MEM_COMMIT: u32 = 0x1000;
const MEM_RESERVE: u32 = 0x2000;
const MEM_RELEASE: u32 = 0x8000;

// mov eax,ecx; sub eax,edx; xor eax,r8d; add eax,r9d;
// sub eax,dword ptr [rsp+0x28]; ret
// Windows x64: RCX,RDX,R8,R9 and fifth argument at [RSP+0x28].
const FIVE_ARG_CODE: &[u8] = &[
    0x8b, 0xc1, 0x2b, 0xc2, 0x44, 0x31, 0xc0, 0x41, 0x03, 0xc1, 0x2b, 0x44, 0x24, 0x28, 0xc3,
];
// mov rax,rsp; and eax,0x0f; ret
const STACK_ALIGNMENT_CODE: &[u8] = &[0x48, 0x89, 0xe0, 0x83, 0xe0, 0x0f, 0xc3];

#[repr(C)]
struct MemoryBasicInformation {
    base_address: *mut c_void,
    allocation_base: *mut c_void,
    allocation_protect: u32,
    partition_id: u16,
    region_size: usize,
    state: u32,
    protect: u32,
    kind: u32,
}

#[link(name = "kernel32")]
unsafe extern "system" {
    fn VirtualAlloc(address: *mut c_void, size: usize, kind: u32, protection: u32) -> *mut c_void;
    fn VirtualProtect(address: *mut c_void, size: usize, protection: u32, old: *mut u32) -> i32;
    fn VirtualQuery(address: *const c_void, info: *mut MemoryBasicInformation, len: usize)
    -> usize;
    fn VirtualFree(address: *mut c_void, size: usize, kind: u32) -> i32;
    fn GetCurrentProcess() -> *mut c_void;
    fn FlushInstructionCache(process: *mut c_void, address: *const c_void, size: usize) -> i32;
    fn RtlAddFunctionTable(table: *mut RuntimeFunction, count: u32, base: u64) -> u8;
    fn RtlDeleteFunctionTable(table: *mut RuntimeFunction) -> u8;
    fn RtlLookupFunctionEntry(
        pc: u64,
        base: *mut u64,
        history: *mut c_void,
    ) -> *mut RuntimeFunction;
    fn RtlVirtualUnwind(
        handler_type: u32,
        image_base: u64,
        control_pc: u64,
        function_entry: *mut RuntimeFunction,
        context_record: *mut c_void,
        handler_data: *mut *mut c_void,
        establisher_frame: *mut u64,
        context_pointers: *mut c_void,
    ) -> *mut c_void;
}

#[repr(C)]
struct RuntimeFunction {
    begin_address: u32,
    end_address: u32,
    unwind_data: u32,
}

struct Allocation {
    address: NonNull<c_void>,
    live: bool,
}

impl Allocation {
    fn new(size: usize) -> io::Result<Self> {
        // SAFETY: request private, page-backed read/write memory; no executable access.
        let address = unsafe {
            VirtualAlloc(
                ptr::null_mut(),
                size,
                MEM_COMMIT | MEM_RESERVE,
                PAGE_READWRITE,
            )
        };
        let address = NonNull::new(address).ok_or_else(io::Error::last_os_error)?;
        Ok(Self {
            address,
            live: true,
        })
    }

    fn release(mut self) -> io::Result<()> {
        // SAFETY: this exact address came from VirtualAlloc and is still owned.
        if unsafe { VirtualFree(self.address.as_ptr(), 0, MEM_RELEASE) } == 0 {
            return Err(io::Error::last_os_error());
        }
        self.live = false;
        Ok(())
    }
}

impl Drop for Allocation {
    fn drop(&mut self) {
        if self.live {
            // SAFETY: best-effort error-path cleanup of our private allocation.
            // A failure here does not become a successful execution receipt.
            unsafe { VirtualFree(self.address.as_ptr(), 0, MEM_RELEASE) };
        }
    }
}

fn protection(address: *mut c_void) -> io::Result<u32> {
    let mut info = MaybeUninit::<MemoryBasicInformation>::uninit();
    // SAFETY: the output pointer addresses a valid full-size uninitialized record.
    let observed = unsafe {
        VirtualQuery(
            address,
            info.as_mut_ptr(),
            size_of::<MemoryBasicInformation>(),
        )
    };
    if observed != size_of::<MemoryBasicInformation>() {
        return Err(io::Error::last_os_error());
    }
    // SAFETY: VirtualQuery reported the complete record size.
    let info = unsafe { info.assume_init() };
    if info.allocation_base != address || info.state != MEM_COMMIT {
        return Err(io::Error::other("R230_ALLOCATION_IDENTITY_OR_STATE_DRIFT"));
    }
    Ok(info.protect)
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct EntryObservation {
    pub value: u32,
    pub protection_before: u32,
    pub protection_after: u32,
    pub released: bool,
}

fn execute_fixed(code: &[u8], args: [u32; 5]) -> io::Result<EntryObservation> {
    // Only original leaf fixtures, exact-verified mapped bytes, and a bounded unit mutant enter here.
    let region = Allocation::new(code.len())?;
    let address = region.address.as_ptr();
    let before = protection(address)?;
    if before != PAGE_READWRITE {
        return Err(io::Error::other("R230_UNEXPECTED_INITIAL_PROTECTION"));
    }
    // SAFETY: region owns at least code.len() RW bytes; the borrowed code slice remains live.
    unsafe { ptr::copy_nonoverlapping(code.as_ptr(), address.cast::<u8>(), code.len()) };
    let mut prior = 0u32;
    // SAFETY: the exact private committed region is RW; transition to RX, never RWX.
    if unsafe { VirtualProtect(address, code.len(), PAGE_EXECUTE_READ, &mut prior) } == 0 {
        return Err(io::Error::last_os_error());
    }
    let after = protection(address)?;
    if prior != PAGE_READWRITE || after != PAGE_EXECUTE_READ {
        return Err(io::Error::other("R230_RX_TRANSITION_DRIFT"));
    }
    // SAFETY: required cache synchronization before execution of copied instructions.
    if unsafe { FlushInstructionCache(GetCurrentProcess(), address, code.len()) } == 0 {
        return Err(io::Error::last_os_error());
    }
    type EntryFn = unsafe extern "system" fn(u32, u32, u32, u32, u32) -> u32;
    // SAFETY: target Windows AMD64 only; both fixed instruction sequences are
    // leaf functions with Win64-compatible returns and no callee-saved writes.
    // We never treat untrusted PE bytes as callable code.
    let entry: EntryFn = unsafe { std::mem::transmute(address) };
    // SAFETY: only the reviewed fixed leaf probes or an intentional bounded unit mutant are called.
    let value = unsafe { entry(args[0], args[1], args[2], args[3], args[4]) };
    region.release()?;
    Ok(EntryObservation {
        value,
        protection_before: before,
        protection_after: after,
        released: true,
    })
}

/// Executes a fixed 15-byte leaf instruction stream with five Win64 arguments.
/// The caller cannot provide or alter executable bytes.
pub fn run_five_arg_probe(args: [u32; 5]) -> io::Result<EntryObservation> {
    execute_fixed(FIVE_ARG_CODE, args)
}

/// Reads RSP & 15 inside a fixed Win64 leaf function, prior to any stack edit.
/// On correctly aligned Win64 calls the entry value must be 8.
pub fn run_stack_alignment_probe() -> io::Result<EntryObservation> {
    execute_fixed(STACK_ALIGNMENT_CODE, [0; 5])
}

/// R233: execute only the original reviewed 15-byte leaf *after* it has passed
/// through the existing bounded PE32+ data-only mapper.
///
/// Input is not a generic loader interface: the exact tiny one-section PE
/// geometry, no directories, raw code bytes, empty raw tail, and image base
/// must match this synthetic acceptance fixture. No arbitrary code is called.
/// Windows imports, guest TLS, unwind, dynamic relocation and game entry
/// execution remain intentionally unsupported.
pub fn run_verified_synthetic_pe_entry(
    source: &[u8],
    args: [u32; 5],
) -> io::Result<EntryObservation> {
    if source.len() != 0x400 {
        return Err(io::Error::other("R233_SYNTHETIC_FILE_LENGTH"));
    }
    let info = crate::inspect(source).map_err(|_| io::Error::other("R233_PE_REJECTED"))?;
    if info.image_base != 0x1_4000_0000
        || info.entry_rva != 0x1000
        || info.image_size != 0x2000
        || info.headers_size != 0x200
        || info.section_count != 1
    {
        return Err(io::Error::other("R233_SYNTHETIC_ENTRY_RVA_MISMATCH"));
    }
    // Validated fixed 0x400-byte input. These constant offsets are in bounds.
    let field = |at: usize| {
        u32::from_le_bytes([source[at], source[at + 1], source[at + 2], source[at + 3]])
    };
    if &source[0x188..0x190] != b".text\0\0\0"
        || field(0x188 + 8) != 0x200
        || field(0x188 + 12) != 0x1000
        || field(0x188 + 16) != 0x200
        || field(0x188 + 20) != 0x200
        || field(0x188 + 36) != 0x6000_0020
    {
        return Err(io::Error::other("R233_UNSUPPORTED_SECTION_LAYOUT"));
    }
    // Directory count and all 16 directory entries must be zero.
    if source[0x98 + 108..0x188].iter().any(|&b| b != 0) {
        return Err(io::Error::other("R233_UNSUPPORTED_DIRECTORIES"));
    }
    if &source[0x200..0x200 + FIVE_ARG_CODE.len()] != FIVE_ARG_CODE {
        return Err(io::Error::other("R233_UNREVIEWED_ENTRY_BYTES"));
    }
    if source[0x200 + FIVE_ARG_CODE.len()..]
        .iter()
        .any(|&b| b != 0)
    {
        return Err(io::Error::other("R233_UNREVIEWED_RAW_TAIL"));
    }
    let mapped = crate::image_map::map_synthetic(source, info.image_base)
        .map_err(|_| io::Error::other("R233_PE_MAP_REJECTED"))?;
    if mapped.dir64_fixups != 0 {
        return Err(io::Error::other("R233_UNEXPECTED_RELOCATION"));
    }
    let entry = mapped
        .bytes
        .get(info.entry_rva as usize..info.entry_rva as usize + FIVE_ARG_CODE.len())
        .ok_or_else(|| io::Error::other("R233_MAPPED_ENTRY_OUT_OF_BOUNDS"))?;
    if entry != FIVE_ARG_CODE {
        return Err(io::Error::other("R233_MAPPED_ENTRY_MISMATCH"));
    }
    // The only executable copy is still the original reviewed Win64 leaf.
    // The untrusted source PE never becomes an executable image.
    execute_fixed(entry, args)
}

// R234 fixed caller: LEA R11,[RIP+0xFF9] (second private page),
// MOV RAX,[R11]; SUB RSP,0x28; CALL RAX; ADD RSP,0x28; RET.
// RCX and RDX reach the callback unchanged. The caller reserves 32 bytes
// of Win64 shadow space and aligns RSP for the nested call.
const IMPORT_CALL_CODE: [u8; 21] = [
    0x4c, 0x8d, 0x1d, 0xf9, 0x0f, 0x00, 0x00, 0x49, 0x8b, 0x03, 0x48, 0x83, 0xec, 0x28, 0xff, 0xd0,
    0x48, 0x83, 0xc4, 0x28, 0xc3,
];
// Version 1, prolog ending at offset 14 (SUB RSP,0x28).
// One UWOP_ALLOC_SMALL (2), OpInfo=4 -> 40 bytes, at code offset 14.
// DWORD-aligned in the second private data page (RVA 0x1100).
const IMPORT_CALL_UNWIND: [u8; 8] = [1, 14, 1, 0, 14, 0x42, 0, 0];

// Win64 SDK CONTEXT layout: 16-byte aligned, 0x4d0 bytes.
// RSP=0x98 and RIP=0xf8, ContextFlags=0x30. Restricted to Windows AMD64.
// Only an isolated, synthetic stack is unwound; it never resumes execution.
#[repr(C, align(16))]
struct R250Context([u8; 0x4d0]);
#[repr(C, align(16))]
struct R250Stack([u64; 16]);

fn r250_verify_virtual_unwind(
    code: *mut u8,
    table: *mut RuntimeFunction,
    pc_offset: u64,
    after_stack_allocation: bool,
    stack_allocation_bytes: u64,
) -> io::Result<()> {
    // Only the two exact independently reviewed native caller layouts.
    let return_slot = match stack_allocation_bytes {
        40 => 5,
        56 => 7,
        _ => return Err(io::Error::other("R250_UNREVIEWED_STACK_LAYOUT")),
    };
    let mut stack = R250Stack([0; 16]);
    // Distinct canonical, non-executable sentinels catch the first wrong slot.
    stack.0[0] = 0x0000_1234_5678_0001;
    stack.0[4] = 0x0000_1234_5678_0004;
    stack.0[5] = 0x0000_1234_5678_0005;
    stack.0[7] = 0x0000_1234_5678_0007;
    let rsp = stack.0.as_mut_ptr() as u64;
    let expected_rip = if after_stack_allocation {
        stack.0[return_slot]
    } else {
        stack.0[0]
    };
    let expected_rsp = rsp
        + if after_stack_allocation {
            stack_allocation_bytes + 8
        } else {
            8
        };
    let mut context = R250Context([0; 0x4d0]);
    let context_bytes = context.0.as_mut_ptr();
    // SAFETY: Win64 CONTEXT is 0x4d0 bytes, aligned to 16. The three
    // documented x64 offsets fit. This is a detached fake context only.
    unsafe {
        ptr::write_unaligned(context_bytes.add(0x30).cast::<u32>(), 0x0010_0003);
        ptr::write_unaligned(context_bytes.add(0x98).cast::<u64>(), rsp);
        ptr::write_unaligned(
            context_bytes.add(0xf8).cast::<u64>(),
            code as u64 + pc_offset,
        );
    }
    let mut handler_data: *mut c_void = ptr::null_mut();
    let mut establisher_frame: u64 = 0;
    // SAFETY: table is registered and live, code is the original fixed RX
    // caller, and the synthetic stack contains all potential return slots.
    // No exception is raised, no arbitrary code is resumed or dispatched.
    let handler = unsafe {
        RtlVirtualUnwind(
            0,
            code as u64,
            code as u64 + pc_offset,
            table,
            context_bytes.cast(),
            &mut handler_data,
            &mut establisher_frame,
            ptr::null_mut(),
        )
    };
    // SAFETY: only bounded CONTEXT register slots are read after the OS call.
    let (actual_rsp, actual_rip) = unsafe {
        (
            ptr::read_unaligned(context_bytes.add(0x98).cast::<u64>()),
            ptr::read_unaligned(context_bytes.add(0xf8).cast::<u64>()),
        )
    };
    if actual_rsp != expected_rsp || actual_rip != expected_rip || !handler.is_null() {
        return Err(io::Error::other(format!(
            "R250_VIRTUAL_UNWIND_FIRST_DIFFERENCE pc={pc_offset} expected_rsp={expected_rsp:#x} actual_rsp={actual_rsp:#x} expected_rip={expected_rip:#x} actual_rip={actual_rip:#x} handler={handler:p}"
        )));
    }
    Ok(())
}

// R250 independently authored two-import non-leaf Win64 caller.
// IAT[0] is a named host service and IAT[1] is synthetic ordinal #77.
// The caller saves volatile args across the first callback, uses 32-byte
// shadow space, and returns a wrapping sum of both callback values.
// RIP displacement at offset 17 targets private data RVA 0x2000.
// RIP displacement at offset 40 targets private data RVA 0x2008.
// R251 original two no-argument Win32 imports, separate from R250's
// named/ordinal synthetic dual mode. Both IAT slots stay private RW.
// R11 is volatile and must be reloaded after the first OS call.
const R251_DUAL_IMPORT_CODE: [u8; 41] = [
    0x4c, 0x8d, 0x1d, 0xf9, 0x0f, 0, 0, 0x49, 0x8b, 0x03, 0x48, 0x83, 0xec, 0x28, 0xff, 0xd0, 0x89,
    0x44, 0x24, 0x20, 0x4c, 0x8d, 0x1d, 0xed, 0x0f, 0, 0, 0x49, 0x8b, 0x03, 0xff, 0xd0, 0x03, 0x44,
    0x24, 0x20, 0x48, 0x83, 0xc4, 0x28, 0xc3,
];

// R290 original Win64 caller: HANDLE(void) -> DWORD(HANDLE). The full
// pointer-width return in RAX is passed to RCX without truncation.
const R290_PROCESS_HANDLE_CODE: [u8; 36] = [
    0x4c, 0x8d, 0x1d, 0xf9, 0x0f, 0, 0, // lea r11,[rip+0xff9] = IAT[0]
    0x49, 0x8b, 0x03, // mov rax,[r11]
    0x48, 0x83, 0xec, 0x28, // sub rsp,40 (shadow space and alignment)
    0xff, 0xd0, // call GetCurrentProcess
    0x48, 0x89, 0xc1, // mov rcx,rax (full HANDLE)
    0x4c, 0x8d, 0x1d, 0xee, 0x0f, 0, 0, // lea r11,[rip+0xfee] = IAT[1]
    0x49, 0x8b, 0x03, // mov rax,[r11]
    0xff, 0xd0, // call GetProcessId(rcx)
    0x48, 0x83, 0xc4, 0x28, 0xc3, // add rsp,40; ret
];

const DUAL_IMPORT_CALL_CODE: [u8; 55] = [
    0x48, 0x83, 0xec, 0x38, 0x48, 0x89, 0x4c, 0x24, 0x20, 0x48, 0x89, 0x54, 0x24, 0x28, 0x48, 0x8b,
    0x05, 0xeb, 0x0f, 0x00, 0x00, 0xff, 0xd0, 0x89, 0x44, 0x24, 0x30, 0x48, 0x8b, 0x4c, 0x24, 0x20,
    0x48, 0x8b, 0x54, 0x24, 0x28, 0x48, 0x8b, 0x05, 0xdc, 0x0f, 0x00, 0x00, 0xff, 0xd0, 0x03, 0x44,
    0x24, 0x30, 0x48, 0x83, 0xc4, 0x38, 0xc3,
];
// SUB RSP,56 finishes at byte 4. UWOP_ALLOC_SMALL, OpInfo=6 -> 56 bytes.
const DUAL_IMPORT_UNWIND: [u8; 8] = [1, 4, 1, 0, 4, 0x62, 0, 0];

extern "system" fn original_host_sub_u32(a: u32, b: u32) -> u32 {
    a.wrapping_sub(b)
}

// Original synthetic Win64 ordinal #77. No Xbox or imported code is used.
const R249_ORDINAL_77: u64 = 0x8000_0000_0000_004d;
extern "system" fn original_host_ordinal77(a: u32, b: u32) -> u32 {
    (a ^ b).wrapping_add(0x1357_9bdf)
}

// Original synthetic guest ABI is u32(u32,u32). The one fixed service
// adapter lowers to the R249 pinned host GetCurrentProcessId u32(void).
extern "system" fn original_host_pid_u32(_a: u32, _b: u32) -> u32 {
    match crate::host_export::probe_host_export("kernel32.dll", "GetCurrentProcessId", "u32-void") {
        Ok(observed) if observed.module_pinned && observed.module_released => observed.process_id,
        _ => 0, // Outer runner rejects sentinel after unwind and page cleanup.
    }
}

fn r234_u16(b: &mut [u8], at: usize, value: u16) {
    b[at..at + 2].copy_from_slice(&value.to_le_bytes());
}
fn r234_u32(b: &mut [u8], at: usize, value: u32) {
    b[at..at + 4].copy_from_slice(&value.to_le_bytes());
}
fn r234_u64(b: &mut [u8], at: usize, value: u64) {
    b[at..at + 8].copy_from_slice(&value.to_le_bytes());
}

/// Original independent R234 PE32+ fixture. Not a title-derived image.
/// Exact bytes are the sole allowlisted input to the synthetic bridge.
fn r234_fixed_source() -> [u8; 0x600] {
    let mut b = [0u8; 0x600];
    b[0..2].copy_from_slice(b"MZ");
    r234_u32(&mut b, 0x3c, 0x80);
    b[0x80..0x84].copy_from_slice(b"PE\0\0");
    r234_u16(&mut b, 0x84, 0x8664);
    r234_u16(&mut b, 0x86, 2);
    r234_u16(&mut b, 0x94, 0xf0);
    const OPT: usize = 0x98;
    const SEC: usize = 0x188;
    r234_u16(&mut b, OPT, 0x20b);
    r234_u32(&mut b, OPT + 16, 0x1000);
    r234_u64(&mut b, OPT + 24, 0x1_4000_0000);
    r234_u32(&mut b, OPT + 32, 0x1000);
    r234_u32(&mut b, OPT + 36, 0x200);
    r234_u32(&mut b, OPT + 56, 0x3000);
    r234_u32(&mut b, OPT + 60, 0x200);
    r234_u32(&mut b, OPT + 108, 2);
    r234_u32(&mut b, OPT + 120, 0x2040);
    r234_u32(&mut b, OPT + 124, 40);
    b[SEC..SEC + 5].copy_from_slice(b".text");
    r234_u32(&mut b, SEC + 8, 0x200);
    r234_u32(&mut b, SEC + 12, 0x1000);
    r234_u32(&mut b, SEC + 16, 0x200);
    r234_u32(&mut b, SEC + 20, 0x200);
    r234_u32(&mut b, SEC + 36, 0x6000_0020);
    let data = SEC + 40;
    b[data..data + 6].copy_from_slice(b".idata");
    r234_u32(&mut b, data + 8, 0x200);
    r234_u32(&mut b, data + 12, 0x2000);
    r234_u32(&mut b, data + 16, 0x200);
    r234_u32(&mut b, data + 20, 0x400);
    r234_u32(&mut b, data + 36, 0xc000_0040);
    b[0x200..0x200 + IMPORT_CALL_CODE.len()].copy_from_slice(&IMPORT_CALL_CODE);
    r234_u64(&mut b, 0x400, 0x20d0); // original IAT thunk
    r234_u32(&mut b, 0x440, 0x20b0); // OriginalFirstThunk
    r234_u32(&mut b, 0x44c, 0x2090); // DLL name RVA
    r234_u32(&mut b, 0x450, 0x2000); // FirstThunk / IAT RVA
    b[0x490..0x4a1].copy_from_slice(b"NEPTUNE_HOST.DLL\0");
    r234_u64(&mut b, 0x4b0, 0x20d0); // lookup thunk
    b[0x4d2..0x4e0].copy_from_slice(b"NeptuneSubU32\0");
    b
}

// Exact original import-by-ordinal variant. Both IAT and ILT use #77.
fn r249_fixed_ordinal_source() -> [u8; 0x600] {
    let mut b = r234_fixed_source();
    r234_u64(&mut b, 0x400, R249_ORDINAL_77);
    r234_u64(&mut b, 0x4b0, R249_ORDINAL_77);
    b
}

// Original R250 two-import fixture, entirely independent of any title.
// The first IAT/ILT entry stays the original name import. The second is
// ordinal #77. The third remains the required zero terminator.
fn r250_fixed_dual_source() -> [u8; 0x600] {
    let mut b = r234_fixed_source();
    b[0x200..0x200 + DUAL_IMPORT_CALL_CODE.len()].copy_from_slice(&DUAL_IMPORT_CALL_CODE);
    r234_u64(&mut b, 0x408, R249_ORDINAL_77);
    r234_u64(&mut b, 0x4b8, R249_ORDINAL_77);
    b
}

// Original one-service named PID adapter PE, with only the exact
// import-symbol bytes changed from the original R234 synthetic image.
fn r250_fixed_pid_source() -> [u8; 0x600] {
    let mut b = r234_fixed_source();
    b[0x4d2..0x4e0].copy_from_slice(b"NeptunePidU32\0");
    b
}

// Independently authored fixed R250 synthetic PE for the real Win32 export.
// Original 21-byte Win64 caller, exact KERNEL32.DLL!GetCurrentProcessId
// import metadata, no unknown or game instructions.
fn r250_fixed_win32_source() -> [u8; 0x600] {
    let mut b = r234_fixed_source();
    b[0x490..0x4a1].fill(0);
    b[0x490..0x49d].copy_from_slice(b"KERNEL32.DLL\0");
    b[0x4d2..0x4e6].copy_from_slice(b"GetCurrentProcessId\0");
    b
}

pub(crate) fn r250_win32_image_matches(source: &[u8]) -> bool {
    source == r250_fixed_win32_source()
}

// R251 independently authored exact 1536-byte synthetic PE32+ image.
// Two KERNEL32.DLL by-name imports; never use executable game code.
fn r251_fixed_two_win32_source() -> [u8; 0x600] {
    let mut b = r250_fixed_win32_source();
    b[0x200..0x200 + R251_DUAL_IMPORT_CODE.len()].copy_from_slice(&R251_DUAL_IMPORT_CODE);
    r234_u64(&mut b, 0x408, 0x20f0);
    r234_u64(&mut b, 0x4b8, 0x20f0);
    b[0x4f2..0x505].copy_from_slice(b"GetCurrentThreadId\0");
    b
}

pub(crate) fn r251_two_win32_image_matches(source: &[u8]) -> bool {
    source == r251_fixed_two_win32_source()
}

// R259: original synthetic API-set image. The only change from the R251
// Win64 caller is the guest DLL name and its descriptor RVA. This fixture
// contains no Xbox title code. The host provider remains pinned kernel32.
fn r259_fixed_api_set_two_win32_source() -> [u8; 0x600] {
    let mut b = r251_fixed_two_win32_source();
    const MODULE: &[u8] = b"api-ms-win-core-processthreads-l1-1-0.dll\0";
    b[0x490..0x4a1].fill(0);
    r234_u32(&mut b, 0x44c, 0x2120);
    b[0x520..0x520 + MODULE.len()].copy_from_slice(MODULE);
    b
}

pub(crate) fn r259_api_set_image_matches(source: &[u8]) -> bool {
    source == r259_fixed_api_set_two_win32_source()
}

fn r290_fixed_process_handle_source() -> [u8; 0x600] {
    let mut b = r259_fixed_api_set_two_win32_source();
    b[0x200..0x200 + R290_PROCESS_HANDLE_CODE.len()].copy_from_slice(&R290_PROCESS_HANDLE_CODE);
    b[0x4d2..0x4e6].fill(0);
    b[0x4d2..0x4e4].copy_from_slice(b"GetCurrentProcess\0");
    b[0x4f2..0x505].fill(0);
    b[0x4f2..0x4ff].copy_from_slice(b"GetProcessId\0");
    b
}

pub(crate) fn r290_process_handle_image_matches(source: &[u8]) -> bool {
    source == r290_fixed_process_handle_source()
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum SyntheticImportKind {
    Named,
    Ordinal,
    Dual,
    NamedPidAdapter,
    // Pointer must come from the pinned, exact kernel32 export owner.
    Win32ProcessId(usize),
    // Resolved typed pointers from one pinned module before any guest IAT write.
    Win32PidThreadId(usize, usize),
    // Same fixed caller, but its import descriptor names the reviewed API set.
    Win32ApiSetPidThreadId(usize, usize),
    Win32ApiSetProcessHandle(usize, usize),
}

// Bind no private IAT slot until ALL required fixed in-process providers
// exist. A missing provider rejects admission without an executable map.
fn fixed_service_table(kind: SyntheticImportKind, available: [bool; 2]) -> io::Result<[usize; 2]> {
    let named = original_host_sub_u32 as *const () as usize;
    let ordinal = original_host_ordinal77 as *const () as usize;
    match kind {
        SyntheticImportKind::Named if available[0] => Ok([named, 0]),
        SyntheticImportKind::Ordinal if available[1] => Ok([ordinal, 0]),
        SyntheticImportKind::Dual if available[0] && available[1] => Ok([named, ordinal]),
        SyntheticImportKind::NamedPidAdapter if available[0] => {
            Ok([original_host_pid_u32 as *const () as usize, 0])
        }
        SyntheticImportKind::Win32ProcessId(pointer) if pointer != 0 => Ok([pointer, 0]),
        SyntheticImportKind::Win32PidThreadId(pid, tid)
        | SyntheticImportKind::Win32ApiSetPidThreadId(pid, tid)
        | SyntheticImportKind::Win32ApiSetProcessHandle(pid, tid)
            if pid != 0 && tid != 0 =>
        {
            Ok([pid, tid])
        }
        _ => Err(io::Error::other("R250_ATOMIC_SERVICE_TABLE_INCOMPLETE")),
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SyntheticImportObservation {
    pub value: u32,
    pub code_before: u32,
    pub code_after: u32,
    pub data_after: u32,
    pub bound_iat_nonzero: bool,
    pub bound_slots: u8,
    pub released: bool,
    pub unwind_registered: bool,
    pub unwind_removed: bool,
    pub virtual_unwind_prolog: bool,
    pub virtual_unwind_body: bool,
    pub virtual_unwind_epilog: bool,
    /// Exact offset within the owned RX caller where native RtlVirtualUnwind
    /// successfully simulated the real add-rsp/ret epilog.
    pub virtual_unwind_epilog_pc: u8,
}

/// Execute an exact original synthetic PE32+ caller through a single host ABI
/// service. This is NOT a generic PE import resolver or executable image loader.
///
/// The PE mapping remains data-only. Only the reviewed 21-byte Win64 caller
/// is copied to a private RX page. Its relative IAT target is an adjacent
/// private RW page containing the address of our *own* Rust callback.
/// No DLL search, LoadLibrary, symbol lookup, title code, guest TLS,
/// guest exception dispatch or arbitrary guest unwind.
pub fn run_verified_synthetic_import_pe(
    source: &[u8],
    a: u32,
    b: u32,
) -> io::Result<SyntheticImportObservation> {
    run_fixed_synthetic_import_pe(source, a, b, SyntheticImportKind::Named)
}

/// Bind only the exact synthetic PE import-by-ordinal #77 to our typed
/// in-process Win64 callback. No arbitrary DLL, title or Xbox service.
pub fn run_verified_synthetic_ordinal_import_pe(
    source: &[u8],
    a: u32,
    b: u32,
) -> io::Result<SyntheticImportObservation> {
    run_fixed_synthetic_import_pe(source, a, b, SyntheticImportKind::Ordinal)
}

/// R250: atomically bind exactly one original named import and ordinal #77.
/// This accepts only the byte-exact original two-service PE fixture. It never
/// executes unknown game instructions or dynamically resolves foreign DLLs.
pub fn run_verified_synthetic_dual_import_pe(
    source: &[u8],
    a: u32,
    b: u32,
) -> io::Result<SyntheticImportObservation> {
    run_fixed_synthetic_import_pe(source, a, b, SyntheticImportKind::Dual)
}

/// A single synthetic NEPTUNE_HOST.DLL!NeptunePidU32 guest service
/// translates through our typed Win64 adapter to one pinned Win32 API.
pub fn run_verified_synthetic_pid_import_pe(
    source: &[u8],
    a: u32,
    b: u32,
) -> io::Result<SyntheticImportObservation> {
    run_fixed_synthetic_import_pe(source, a, b, SyntheticImportKind::NamedPidAdapter)
}

/// Real Win32 GetCurrentProcessId is admitted only through its pinned
/// kernel32 owner in host_export.rs. No guest-driven DLL resolution.
pub(crate) fn run_verified_synthetic_win32_import_pe(
    source: &[u8],
    host_pointer: *const c_void,
) -> io::Result<SyntheticImportObservation> {
    if host_pointer.is_null() {
        return Err(io::Error::other("R250_NULL_HOST_EXPORT_NO_EXECUTION"));
    }
    run_fixed_synthetic_import_pe(
        source,
        0,
        0,
        SyntheticImportKind::Win32ProcessId(host_pointer as usize),
    )
}

/// R251 resolves both host OS exports under one module pin before
/// any guest executable allocation. Only exact synthetic image admitted.
pub(crate) fn run_verified_synthetic_two_win32_import_pe(
    source: &[u8],
    pid: *const c_void,
    tid: *const c_void,
) -> io::Result<SyntheticImportObservation> {
    run_fixed_synthetic_import_pe(
        source,
        0,
        0,
        SyntheticImportKind::Win32PidThreadId(pid as usize, tid as usize),
    )
}

/// R259 admits only the original 0x600-byte API-set PE fixture and its
/// two already reviewed DWORD WINAPI(void) imports, not an arbitrary API-set
/// DLL or guest title. Provider pointers must be pinned and non-null.
pub(crate) fn run_verified_synthetic_two_apiset_win32_import_pe(
    source: &[u8],
    pid: *const c_void,
    tid: *const c_void,
) -> io::Result<SyntheticImportObservation> {
    run_fixed_synthetic_import_pe(
        source,
        0,
        0,
        SyntheticImportKind::Win32ApiSetPidThreadId(pid as usize, tid as usize),
    )
}

pub(crate) fn run_verified_synthetic_process_handle_pe(
    source: &[u8],
    current_process: *const c_void,
    process_id: *const c_void,
) -> io::Result<SyntheticImportObservation> {
    run_fixed_synthetic_import_pe(
        source,
        0,
        0,
        SyntheticImportKind::Win32ApiSetProcessHandle(
            current_process as usize,
            process_id as usize,
        ),
    )
}

fn run_fixed_synthetic_import_pe(
    source: &[u8],
    a: u32,
    b: u32,
    kind: SyntheticImportKind,
) -> io::Result<SyntheticImportObservation> {
    let expected = match kind {
        SyntheticImportKind::Named => r234_fixed_source(),
        SyntheticImportKind::Ordinal => r249_fixed_ordinal_source(),
        SyntheticImportKind::Dual => r250_fixed_dual_source(),
        SyntheticImportKind::NamedPidAdapter => r250_fixed_pid_source(),
        SyntheticImportKind::Win32ProcessId(_) => r250_fixed_win32_source(),
        SyntheticImportKind::Win32PidThreadId(_, _) => r251_fixed_two_win32_source(),
        SyntheticImportKind::Win32ApiSetPidThreadId(_, _) => r259_fixed_api_set_two_win32_source(),
        SyntheticImportKind::Win32ApiSetProcessHandle(_, _) => r290_fixed_process_handle_source(),
    };
    let (call_code, unwind_code): (&[u8], &[u8]) = match kind {
        SyntheticImportKind::Dual => (&DUAL_IMPORT_CALL_CODE, &DUAL_IMPORT_UNWIND),
        SyntheticImportKind::Win32PidThreadId(_, _)
        | SyntheticImportKind::Win32ApiSetPidThreadId(_, _) => {
            (&R251_DUAL_IMPORT_CODE, &IMPORT_CALL_UNWIND)
        }
        SyntheticImportKind::Win32ApiSetProcessHandle(_, _) => {
            (&R290_PROCESS_HANDLE_CODE, &IMPORT_CALL_UNWIND)
        }
        _ => (&IMPORT_CALL_CODE, &IMPORT_CALL_UNWIND),
    };
    if source != expected {
        return Err(io::Error::other("R249_NOT_EXACT_REGISTERED_IMPORT_IMAGE"));
    }
    let info = crate::inspect(source).map_err(|_| io::Error::other("R234_INVALID_PE"))?;
    if info.image_base != 0x1_4000_0000
        || info.entry_rva != 0x1000
        || info.image_size != 0x3000
        || info.headers_size != 0x200
        || info.section_count != 2
    {
        return Err(io::Error::other("R234_UNSUPPORTED_IMAGE_LAYOUT"));
    }
    // Reuse R228's actual bounded import-descriptor parser, not a text match.
    let imports = crate::import_scan::scan_import_names(
        &mut std::io::Cursor::new(source),
        source.len() as u64,
    )
    .map_err(|_| io::Error::other("R234_IMPORT_DESCRIPTOR_REJECTED"))?;
    let expected_module = match kind {
        SyntheticImportKind::Win32ProcessId(_) | SyntheticImportKind::Win32PidThreadId(_, _) => {
            "KERNEL32.DLL"
        }
        SyntheticImportKind::Win32ApiSetPidThreadId(_, _)
        | SyntheticImportKind::Win32ApiSetProcessHandle(_, _) => {
            "api-ms-win-core-processthreads-l1-1-0.dll"
        }
        _ => "NEPTUNE_HOST.DLL",
    };
    if imports.len() != 1 || imports[0] != expected_module {
        return Err(io::Error::other("R250_IMPORT_NAME_REJECTED"));
    }
    // Scan actual bounded name/ordinal thunk metadata for EVERY variant.
    let symbols = crate::import_scan::scan_import_symbols(
        &mut std::io::Cursor::new(source),
        source.len() as u64,
    )
    .map_err(|_| io::Error::other("R250_IMPORT_SYMBOL_SCAN_REJECTED"))?;
    let expected_counts = match kind {
        SyntheticImportKind::Named
        | SyntheticImportKind::NamedPidAdapter
        | SyntheticImportKind::Win32ProcessId(_) => (1, 1, 0),
        SyntheticImportKind::Ordinal => (1, 0, 1),
        SyntheticImportKind::Dual => (1, 1, 1),
        SyntheticImportKind::Win32PidThreadId(_, _)
        | SyntheticImportKind::Win32ApiSetPidThreadId(_, _)
        | SyntheticImportKind::Win32ApiSetProcessHandle(_, _) => (1, 2, 0),
    };
    if (symbols.modules, symbols.named, symbols.ordinal) != expected_counts {
        return Err(io::Error::other("R250_IMPORT_SYMBOL_COUNT_MISMATCH"));
    }
    let mapped = crate::image_map::map_synthetic(source, info.image_base)
        .map_err(|_| io::Error::other("R234_IMAGE_MAPPING_REJECTED"))?;
    let source_slots = match kind {
        SyntheticImportKind::Named | SyntheticImportKind::NamedPidAdapter => [0x20d0_u64, 0],
        SyntheticImportKind::Ordinal => [R249_ORDINAL_77, 0],
        SyntheticImportKind::Dual => [0x20d0, R249_ORDINAL_77],
        SyntheticImportKind::Win32ProcessId(_) => [0x20d0, 0],
        SyntheticImportKind::Win32PidThreadId(_, _)
        | SyntheticImportKind::Win32ApiSetPidThreadId(_, _)
        | SyntheticImportKind::Win32ApiSetProcessHandle(_, _) => [0x20d0, 0x20f0],
    };
    let mut source_iat = [0u8; 16];
    source_iat[..8].copy_from_slice(&source_slots[0].to_le_bytes());
    source_iat[8..].copy_from_slice(&source_slots[1].to_le_bytes());
    if mapped.dir64_fixups != 0
        || mapped.bytes.get(0x1000..0x1000 + call_code.len()) != Some(call_code)
        || mapped.bytes.get(0x2000..0x2010) != Some(source_iat.as_slice())
    {
        return Err(io::Error::other("R250_MAPPED_CODE_OR_IAT_MISMATCH"));
    }
    // Fail before allocation unless every required exact host service exists.
    let host_pointers = fixed_service_table(kind, [true, true])?;
    let bound_slots = if matches!(
        kind,
        SyntheticImportKind::Dual
            | SyntheticImportKind::Win32PidThreadId(_, _)
            | SyntheticImportKind::Win32ApiSetPidThreadId(_, _)
            | SyntheticImportKind::Win32ApiSetProcessHandle(_, _)
    ) {
        2
    } else {
        1
    };

    // Adjacent private pages preserve the RVA delta from 0x1000 to 0x2000.
    // Only code becomes RX. The IAT page remains RW and is never executable.
    let owned = Allocation::new(0x2000)?;
    let code = owned.address.as_ptr().cast::<u8>();
    // SAFETY: the allocation is 8192 bytes, so the second 4096-byte page is in bounds.
    let data = unsafe { code.add(0x1000) };
    let before = protection(code.cast())?;
    if before != PAGE_READWRITE {
        return Err(io::Error::other("R234_CODE_NOT_INITIAL_RW"));
    }
    // SAFETY: first page is RW and large enough for the exact fixed caller.
    unsafe { ptr::copy_nonoverlapping(call_code.as_ptr(), code, call_code.len()) };
    // The provider set was resolved in full BEFORE VirtualAlloc. Bind one or
    // two contiguous private slots; missing or altered slots reject the call.
    for (slot, pointer) in host_pointers[..bound_slots].iter().copied().enumerate() {
        // SAFETY: second page is private RW; two aligned usize slots fit.
        unsafe { ptr::write(data.cast::<usize>().add(slot), pointer) };
    }
    let bound_iat_nonzero = host_pointers[..bound_slots]
        .iter()
        .copied()
        .enumerate()
        .all(|(slot, pointer)| {
            pointer != 0
                    // SAFETY: only initialized slots in the owned second page.
                    && unsafe { ptr::read(data.cast::<usize>().add(slot)) } == pointer
        });
    if !bound_iat_nonzero {
        return Err(io::Error::other("R250_IAT_BINDING_DRIFT"));
    }

    let mut prior = 0;
    // SAFETY: protect only the first page; never turn the second IAT page executable.
    if unsafe { VirtualProtect(code.cast(), 0x1000, PAGE_EXECUTE_READ, &mut prior) } == 0 {
        return Err(io::Error::last_os_error());
    }
    let after = protection(code.cast())?;
    if prior != PAGE_READWRITE || after != PAGE_EXECUTE_READ {
        return Err(io::Error::other("R234_WX_CODE_PROTECTION_DRIFT"));
    }
    let mut data_info = MaybeUninit::<MemoryBasicInformation>::uninit();
    // SAFETY: output points to a correctly sized mutable record.
    let queried = unsafe {
        VirtualQuery(
            data.cast(),
            data_info.as_mut_ptr(),
            size_of::<MemoryBasicInformation>(),
        )
    };
    if queried != size_of::<MemoryBasicInformation>() {
        return Err(io::Error::last_os_error());
    }
    // SAFETY: VirtualQuery filled the full record.
    let data_info = unsafe { data_info.assume_init() };
    if data_info.base_address != data.cast()
        || data_info.allocation_base != code.cast()
        || data_info.state != MEM_COMMIT
        || data_info.protect != PAGE_READWRITE
    {
        return Err(io::Error::other("R234_IAT_PAGE_NOT_PRIVATE_RW"));
    }
    // SAFETY: synchronize freshly copied, fixed instructions before call.
    if unsafe { FlushInstructionCache(GetCurrentProcess(), code.cast(), call_code.len()) } == 0 {
        return Err(io::Error::last_os_error());
    }

    // R249/R250: non-leaf callers need their *exact* stack allocation metadata.
    // The R250 prolog allocates 56 bytes; the R234 prolog allocates 40 bytes.
    // Metadata is stored only in the owned RW data page, never in source PE.
    // SAFETY: data page is private, RW and at least 0x108 bytes long.
    unsafe {
        ptr::copy_nonoverlapping(unwind_code.as_ptr(), data.add(0x100), unwind_code.len());
    }
    let mut function = Box::new(RuntimeFunction {
        begin_address: 0,
        end_address: call_code.len() as u32,
        unwind_data: 0x1100,
    });
    let table = function.as_mut() as *mut RuntimeFunction;
    let pc = code as u64
        + if kind == SyntheticImportKind::Dual {
            44
        } else {
            14
        };
    let mut lookup_base = 0u64;
    // SAFETY: query only a known address within our own RX page.
    if !unsafe { RtlLookupFunctionEntry(pc, &mut lookup_base, ptr::null_mut()) }.is_null() {
        return Err(io::Error::other(
            "R249_STALE_UNWIND_ENTRY_BEFORE_REGISTRATION",
        ));
    }
    // SAFETY: table is a stable Box, metadata is valid, and both private
    // pages outlive registration; exactly one original fixed caller.
    if unsafe { RtlAddFunctionTable(table, 1, code as u64) } == 0 {
        return Err(io::Error::other("R249_ADD_FUNCTION_TABLE_FAILED"));
    }
    // SAFETY: the table remains registered and its Box is live.
    let found = unsafe { RtlLookupFunctionEntry(pc, &mut lookup_base, ptr::null_mut()) };
    let unwind_registered = found == table && lookup_base == code as u64;
    if !unwind_registered {
        // SAFETY: remove the exact table pointer just registered.
        if unsafe { RtlDeleteFunctionTable(table) } == 0 {
            // Do not free table/code while Windows could still reference them.
            std::mem::forget(function);
            std::mem::forget(owned);
            return Err(io::Error::other("R249_UNWIND_TEARDOWN_FAILED_LEAKED"));
        }
        return Err(io::Error::other("R249_UNWIND_LOOKUP_MISMATCH"));
    }

    // R293: a two-call bridge has executable body at +16; it does NOT have
    // an epilog there. Previously virtual_unwind_epilog was true after only
    // checking +16 for R251/R259/R290. Use the real end-of-function byte
    // positions and let Windows unwind them before reporting an epilog PASS.
    let epilog_pc: u8 = match kind {
        SyntheticImportKind::Dual => 50,
        SyntheticImportKind::Win32PidThreadId(_, _)
        | SyntheticImportKind::Win32ApiSetPidThreadId(_, _) => 36,
        SyntheticImportKind::Win32ApiSetProcessHandle(_, _) => 31,
        _ => 16,
    };
    const EPILOG40: &[u8] = &[0x48, 0x83, 0xc4, 0x28, 0xc3];
    const EPILOG56: &[u8] = &[0x48, 0x83, 0xc4, 0x38, 0xc3];
    let expected_epilog = if kind == SyntheticImportKind::Dual {
        EPILOG56
    } else {
        EPILOG40
    };
    if call_code.get(usize::from(epilog_pc)..) != Some(expected_epilog) {
        return Err(io::Error::other("R293_UNREGISTERED_EPILOG_LAYOUT"));
    }

    // R250: exercise the actual registered R249 metadata, not a duplicate
    // table. All contexts use owned fake stacks; none can dispatch an exception.
    let semantic_check = (|| {
        if kind == SyntheticImportKind::Dual {
            // The distinct 55-byte dual caller allocates 56 bytes at +0..+4.
            r250_verify_virtual_unwind(code, table, 3, false, 56)?;
            r250_verify_virtual_unwind(code, table, 23, true, 56)?;
            r250_verify_virtual_unwind(code, table, u64::from(epilog_pc), true, 56)?;
        } else {
            // All other fixed callers allocate 40 bytes at +10..+14.
            r250_verify_virtual_unwind(code, table, 10, false, 40)?;
            r250_verify_virtual_unwind(code, table, 14, true, 40)?;
            if epilog_pc != 16 {
                // Preserve the preexisting mid-body +16 regression for two-call bridges.
                r250_verify_virtual_unwind(code, table, 16, true, 40)?;
            }
            r250_verify_virtual_unwind(code, table, u64::from(epilog_pc), true, 40)?;
        }
        Ok::<(), io::Error>(())
    })();
    if let Err(err) = semantic_check {
        // SAFETY: unwind validation has finished; unregister before releasing.
        if unsafe { RtlDeleteFunctionTable(table) } == 0 {
            std::mem::forget(function);
            std::mem::forget(owned);
            return Err(io::Error::other(
                "R250_UNWIND_FAILURE_TEARDOWN_FAILED_LEAKED",
            ));
        }
        return Err(err);
    }

    type GuestCaller = unsafe extern "system" fn(u32, u32) -> u32;
    // SAFETY: exact original instruction bytes have no unknown branch, write
    // only volatile RAX/R11, allocate Win64 shadow space, restore RSP and call
    // only our in-process, non-unwinding, owner-controlled callback address.
    // There are no fallible Rust operations between registration and deletion.
    let entry: GuestCaller = unsafe { std::mem::transmute(code) };
    let value = unsafe { entry(a, b) };
    // SAFETY: no executing caller or other thread owns this fixed code now.
    if unsafe { RtlDeleteFunctionTable(table) } == 0 {
        std::mem::forget(function);
        std::mem::forget(owned);
        return Err(io::Error::other("R249_UNWIND_TEARDOWN_FAILED_LEAKED"));
    }
    // SAFETY: verify the dynamic table is gone before VirtualFree.
    let unwind_removed =
        unsafe { RtlLookupFunctionEntry(pc, &mut lookup_base, ptr::null_mut()) }.is_null();
    if !unwind_removed {
        std::mem::forget(function);
        std::mem::forget(owned);
        return Err(io::Error::other("R249_UNWIND_STILL_VISIBLE_LEAKED"));
    }
    // Once unregistered, the table and both code/data pages may be released.
    drop(function);
    owned.release()?;
    if kind == SyntheticImportKind::NamedPidAdapter && (value == 0 || value != std::process::id()) {
        return Err(io::Error::other("R250_GUEST_PID_HOST_ORACLE_MISMATCH"));
    }
    Ok(SyntheticImportObservation {
        value,
        code_before: before,
        code_after: after,
        data_after: data_info.protect,
        bound_iat_nonzero,
        bound_slots: bound_slots as u8,
        released: true,
        unwind_registered,
        unwind_removed,
        virtual_unwind_prolog: true,
        virtual_unwind_body: true,
        virtual_unwind_epilog: true,
        virtual_unwind_epilog_pc: epilog_pc,
    })
}

// R268 independently authored Win64 six-argument IAT caller.
// Entry receives six u64 values. After sub rsp,56, stack parameters from
// the incoming frame move from [rsp+0x60/0x68] to [rsp+0x20/0x28] for
// a second Win64 call. RCX/RDX/R8/R9 are never altered.
const R268_SIX_CALL: [u8; 38] = [
    0x48, 0x83, 0xec, 0x38, // sub rsp,56
    0x48, 0x8b, 0x44, 0x24, 0x60, // mov rax,[rsp+0x60]
    0x48, 0x89, 0x44, 0x24, 0x20, // mov [rsp+0x20],rax
    0x48, 0x8b, 0x44, 0x24, 0x68, // mov rax,[rsp+0x68]
    0x48, 0x89, 0x44, 0x24, 0x28, // mov [rsp+0x28],rax
    0x48, 0x8b, 0x05, 0xe1, 0x0f, 0, 0, // mov rax,[rip+0xfe1] => RVA 0x2000
    0xff, 0xd0, // call rax
    0x48, 0x83, 0xc4, 0x38, // add rsp,56
    0xc3, // ret
];
const R268_SIX_UNWIND: [u8; 8] = [1, 4, 1, 0, 4, 0x62, 0, 0];

fn r268_fixed_source() -> [u8; 0x600] {
    let mut b = r234_fixed_source();
    b[0x200..0x400].fill(0);
    b[0x200..0x200 + R268_SIX_CALL.len()].copy_from_slice(&R268_SIX_CALL);
    b[0x4d2..0x4e0].copy_from_slice(b"NeptuneSixU64\0");
    b
}

/// Return the solely admitted original synthetic PE32+ test image.
/// This does not admit any caller-supplied guest code.
pub fn r268_original_fixture() -> [u8; 0x600] {
    r268_fixed_source()
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SixArgObservation {
    pub value: u64,
    pub code_before: u32,
    pub code_after: u32,
    pub iat_after: u32,
    pub iat_bound: bool,
    pub unwind_registered: bool,
    pub unwind_removed: bool,
    pub released: bool,
}

// This independent fixed callback is never provided by a guest.
extern "system" fn r268_owned_six_u64(a: u64, b: u64, c: u64, d: u64, e: u64, f: u64) -> u64 {
    a.wrapping_mul(3)
        .wrapping_add(b.wrapping_mul(5))
        .wrapping_add(c.wrapping_mul(7))
        .wrapping_add(d.wrapping_mul(11))
        .wrapping_add(e.wrapping_mul(13))
        .wrapping_add(f.wrapping_mul(17))
}

// R269 composes R268's byte-exact caller and R266's owned Win32 thread
// lifetime. These two tokens are opaque fixture constants, NOT pointers
// obtained from a guest PE; the service never dereferences guest addresses.
const R269_THREAD_ENTRY_TOKEN: u64 = 0x4e45_5054_0100_0001;
const R269_THREAD_ID_TOKEN: u64 = 0x4e45_5054_0100_0002;
const R269_THREAD_STACK: u64 = 0x1_0000;

fn r269_fixed_source() -> [u8; 0x600] {
    let mut image = r268_fixed_source();
    image[0x4d2..0x4e0].copy_from_slice(b"NeptuneThread\0");
    image
}

/// The only admitted R269 source. Not an executable from GAME.
pub fn r269_original_thread_fixture() -> [u8; 0x600] {
    r269_fixed_source()
}

fn r269_args_reviewed(args: [u64; 6]) -> bool {
    args[0] == 0
        && args[1] == R269_THREAD_STACK
        && args[2] == R269_THREAD_ENTRY_TOKEN
        && args[3] <= u32::MAX as u64
        && args[4] == u64::from(crate::thread_abi::CREATE_SUSPENDED)
        && args[5] == R269_THREAD_ID_TOKEN
}

// No user or guest address crosses this service boundary. It can create
// exactly one suspended owned Windows thread, then resumes, joins and closes
// through R266. Returning u64::MAX explicitly reports a rejected/incomplete
// host observation without unwinding across the synthetic IAT frame.
extern "system" fn r269_owned_thread_provider(
    attributes: u64,
    stack: u64,
    entry_token: u64,
    input: u64,
    flags: u64,
    thread_id_token: u64,
) -> u64 {
    let args = [
        attributes,
        stack,
        entry_token,
        input,
        flags,
        thread_id_token,
    ];
    if !r269_args_reviewed(args) {
        return u64::MAX;
    }
    match crate::thread_abi::run_owned_create_thread_probe(
        input as u32,
        crate::thread_abi::CREATE_SUSPENDED,
    ) {
        Ok(observed) if observed.handle_closed => {
            (u64::from(observed.published_thread_id) << 32) | u64::from(observed.exit_code)
        }
        _ => u64::MAX,
    }
}

/// Original synthetic PE32+ -> private Win64 six-arg IAT -> fixed owned
/// provider -> one real joined Win32 thread. No title or arbitrary guest
/// code is admitted, and no raw guest pointer is interpreted as a handle.
pub fn run_verified_owned_thread_import_pe(
    source: &[u8],
    args: [u64; 6],
) -> io::Result<SixArgObservation> {
    if source != r269_fixed_source() {
        return Err(io::Error::other("R269_UNREVIEWED_SOURCE_NO_EXECUTION"));
    }
    if !r269_args_reviewed(args) {
        return Err(io::Error::other(
            "R269_UNREVIEWED_THREAD_CONTRACT_NO_EXECUTION",
        ));
    }
    let observation = execute_fixed_six_arg_import_pe(
        source,
        args,
        &r269_fixed_source(),
        r269_owned_thread_provider,
    )?;
    if observation.value == u64::MAX
        || observation.value >> 32 == 0
        || (observation.value as u32) != ((args[3] as u32).rotate_left(7) ^ 0x59a6_d20f)
    {
        return Err(io::Error::other("R269_THREAD_HOST_RESULT_DIVERGENCE"));
    }
    Ok(observation)
}

type SixArgService = extern "system" fn(u64, u64, u64, u64, u64, u64) -> u64;

/// Byte-exact synthetic PE32+ to one private Win64 IAT to six owned u64
/// arguments. All non-fixture inputs are rejected before allocation.
/// Never executes user-provided or game machine code.
pub fn run_verified_six_arg_import_pe(
    source: &[u8],
    args: [u64; 6],
) -> io::Result<SixArgObservation> {
    execute_fixed_six_arg_import_pe(source, args, &r268_fixed_source(), r268_owned_six_u64)
}

// Internal only: both original fixtures are byte-exact, and the only two
// admitted providers are compiled functions owned by this module.
fn execute_fixed_six_arg_import_pe(
    source: &[u8],
    args: [u64; 6],
    expected: &[u8; 0x600],
    provider: SixArgService,
) -> io::Result<SixArgObservation> {
    if source != expected {
        return Err(io::Error::other("R268_UNREVIEWED_SOURCE_NO_EXECUTION"));
    }
    let info = crate::inspect(source).map_err(|_| io::Error::other("R268_PE_INVALID"))?;
    if info.image_base != 0x1_4000_0000
        || info.entry_rva != 0x1000
        || info.image_size != 0x3000
        || info.section_count != 2
        || info.headers_size != 0x200
    {
        return Err(io::Error::other("R268_IMAGE_METADATA_DRIFT"));
    }
    let imports = crate::import_scan::scan_import_names(
        &mut std::io::Cursor::new(source),
        source.len() as u64,
    )
    .map_err(|_| io::Error::other("R268_IMPORT_SCAN_FAILED"))?;
    let symbols = crate::import_scan::scan_import_symbols(
        &mut std::io::Cursor::new(source),
        source.len() as u64,
    )
    .map_err(|_| io::Error::other("R268_SYMBOL_SCAN_FAILED"))?;
    if imports.as_slice() != ["NEPTUNE_HOST.DLL"]
        || (symbols.modules, symbols.named, symbols.ordinal) != (1, 1, 0)
    {
        return Err(io::Error::other("R268_IMPORT_CONTRACT_DRIFT"));
    }
    let mapped = crate::image_map::map_synthetic(source, info.image_base)
        .map_err(|_| io::Error::other("R268_MAP_REJECTED"))?;
    if mapped.dir64_fixups != 0
        || mapped.bytes.get(0x1000..0x1000 + R268_SIX_CALL.len()) != Some(R268_SIX_CALL.as_slice())
        || mapped.bytes.get(0x2000..0x2008) != Some(0x20d0u64.to_le_bytes().as_slice())
    {
        return Err(io::Error::other("R268_MAPPED_MACHINE_OR_IAT_DRIFT"));
    }

    let owned = Allocation::new(0x2000)?;
    let code = owned.address.as_ptr().cast::<u8>();
    // SAFETY: exactly two committed private pages, code first and IAT second.
    let data = unsafe { code.add(0x1000) };
    let before = protection(code.cast())?;
    if before != PAGE_READWRITE {
        return Err(io::Error::other("R268_INITIAL_WX_DRIFT"));
    }
    // SAFETY: exact reviewed 38 bytes fit in the owned first RW page.
    unsafe { ptr::copy_nonoverlapping(R268_SIX_CALL.as_ptr(), code, R268_SIX_CALL.len()) };
    let callback = provider as *const () as usize;
    // SAFETY: second page is owned RW; one aligned 64-bit pointer is stored.
    unsafe { ptr::write(data.cast::<usize>(), callback) };
    let bound = callback != 0 && unsafe { ptr::read(data.cast::<usize>()) } == callback;
    if !bound {
        return Err(io::Error::other("R268_IAT_BINDING_DRIFT"));
    }

    let mut old = 0u32;
    // SAFETY: executable protection is restricted to code page; IAT stays RW.
    if unsafe { VirtualProtect(code.cast(), 0x1000, PAGE_EXECUTE_READ, &mut old) } == 0 {
        return Err(io::Error::last_os_error());
    }
    let after = protection(code.cast())?;
    if old != PAGE_READWRITE || after != PAGE_EXECUTE_READ {
        return Err(io::Error::other("R268_WX_PROTECTION_DRIFT"));
    }
    let mut info = MaybeUninit::<MemoryBasicInformation>::uninit();
    // SAFETY: full record output for VirtualQuery of the private IAT page.
    let got = unsafe {
        VirtualQuery(
            data.cast(),
            info.as_mut_ptr(),
            size_of::<MemoryBasicInformation>(),
        )
    };
    if got != size_of::<MemoryBasicInformation>() {
        return Err(io::Error::last_os_error());
    }
    // SAFETY: VirtualQuery reported a complete record.
    let data_state = unsafe { info.assume_init() };
    if data_state.base_address != data.cast()
        || data_state.allocation_base != code.cast()
        || data_state.state != MEM_COMMIT
        || data_state.protect != PAGE_READWRITE
    {
        return Err(io::Error::other("R268_PRIVATE_IAT_PROTECTION_DRIFT"));
    }
    // SAFETY: fixed written code only, synchronize before first execution.
    if unsafe { FlushInstructionCache(GetCurrentProcess(), code.cast(), R268_SIX_CALL.len()) } == 0
    {
        return Err(io::Error::last_os_error());
    }
    // The unwind record lives on the RW data page and remains owned until
    // the dynamic table is removed. UWOP_ALLOC_SMALL records 56 stack bytes.
    // SAFETY: the 8-byte record fits in the second owned RW page at 0x100.
    unsafe {
        ptr::copy_nonoverlapping(
            R268_SIX_UNWIND.as_ptr(),
            data.add(0x100),
            R268_SIX_UNWIND.len(),
        )
    };
    let mut function = Box::new(RuntimeFunction {
        begin_address: 0,
        end_address: R268_SIX_CALL.len() as u32,
        unwind_data: 0x1100,
    });
    let table = function.as_mut() as *mut RuntimeFunction;
    let pc = code as u64 + 24;
    let mut lookup_base = 0u64;
    // SAFETY: only the known private code PC is inspected.
    if !unsafe { RtlLookupFunctionEntry(pc, &mut lookup_base, ptr::null_mut()) }.is_null() {
        return Err(io::Error::other("R268_UNEXPECTED_OLD_UNWIND"));
    }
    // SAFETY: stable boxed table and live executable/private data pages.
    if unsafe { RtlAddFunctionTable(table, 1, code as u64) } == 0 {
        return Err(io::Error::other("R268_REGISTER_UNWIND_FAILED"));
    }
    // Complete every fallible operation while registered, then unregister
    // before either code or data can be released. No unwinding through JIT.
    let measured = (|| -> io::Result<(u64, bool)> {
        // SAFETY: address is inside the original 38-byte fixed caller.
        let found = unsafe { RtlLookupFunctionEntry(pc, &mut lookup_base, ptr::null_mut()) };
        let registered = found == table && lookup_base == code as u64;
        if !registered {
            return Err(io::Error::other("R268_UNWIND_LOOKUP_DRIFT"));
        }
        r250_verify_virtual_unwind(code, table, 3, false, 56)?;
        r250_verify_virtual_unwind(code, table, 24, true, 56)?;
        r250_verify_virtual_unwind(code, table, 33, true, 56)?;
        type Entry = unsafe extern "system" fn(u64, u64, u64, u64, u64, u64) -> u64;
        // SAFETY: only the fixed byte-exact Win64 caller runs; RCX/RDX/R8/R9
        // and both 64-bit stack args are passed to the owned fixed callback.
        let entry: Entry = unsafe { std::mem::transmute(code) };
        let value = unsafe { entry(args[0], args[1], args[2], args[3], args[4], args[5]) };
        Ok((value, registered))
    })();
    // SAFETY: no worker thread executes this byte sequence; unregister now.
    if unsafe { RtlDeleteFunctionTable(table) } == 0 {
        // Don't free a function table/code that OS unwinder may still see.
        std::mem::forget(function);
        std::mem::forget(owned);
        return Err(io::Error::other("R268_UNWIND_TEARDOWN_FAILED_LEAKED"));
    }
    let unwind_removed =
        unsafe { RtlLookupFunctionEntry(pc, &mut lookup_base, ptr::null_mut()) }.is_null();
    if !unwind_removed {
        std::mem::forget(function);
        std::mem::forget(owned);
        return Err(io::Error::other("R268_STALE_UNWIND_TABLE_LEAKED"));
    }
    drop(function);
    // No successful report unless the private mapping is released.
    owned.release()?;
    let (value, registered) = measured?;
    Ok(SixArgObservation {
        value,
        code_before: before,
        code_after: after,
        iat_after: data_state.protect,
        iat_bound: bound,
        unwind_registered: registered,
        unwind_removed,
        released: true,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn r250_missing_provider_rejects_before_private_iat_allocation() {
        for available in [[false, false], [false, true], [true, false]] {
            let failure = fixed_service_table(SyntheticImportKind::Dual, available)
                .expect_err("R250 partial service set must reject before allocation");
            assert_eq!(failure.to_string(), "R250_ATOMIC_SERVICE_TABLE_INCOMPLETE");
        }
        let bound = fixed_service_table(SyntheticImportKind::Dual, [true, true])
            .expect("R250 both original owned callbacks registered");
        assert_ne!(bound[0], 0);
        assert_ne!(bound[1], 0);
        assert_ne!(bound[0], bound[1]);
        assert_eq!(DUAL_IMPORT_CALL_CODE.len(), 55);
        assert_eq!(DUAL_IMPORT_UNWIND, [1, 4, 1, 0, 4, 0x62, 0, 0]);
        println!("R250_PROVIDER_ATOMIC_ADMISSION_PASS absent_sets=3 complete_sets=1");
    }

    #[test]
    fn r251_two_win32_host_providers_reject_partial_set_before_any_iat_write() {
        for (pid, tid) in [(101, 0), (0, 202), (0, 0)] {
            let bad = fixed_service_table(
                SyntheticImportKind::Win32PidThreadId(pid, tid),
                [true, true],
            );
            assert!(bad.is_err(), "R251_PARTIAL_PROVIDER_SET_ACCEPTED");
        }
        let good = fixed_service_table(
            SyntheticImportKind::Win32PidThreadId(101, 202),
            [true, true],
        )
        .unwrap();
        assert_eq!(good, [101, 202]);
        println!("R251_ATOMIC_STAGING_NEGATIVE_PASS missing=3 positive=1");
    }

    #[test]
    fn one_opcode_mutant_reaches_first_difference_not_same_answer() {
        let input = [0x1234_5678, 0x1020_3040, 0xace0_bdf0, 17, 34];
        let reference = run_five_arg_probe(input).unwrap().value;
        // Replace "sub eax,edx" with equally sized "add eax,edx".
        // Never execute invalid opcodes or memory outside our private page.
        static MUTATED: [u8; 15] = [
            0x8b, 0xc1, 0x03, 0xc2, 0x44, 0x31, 0xc0, 0x41, 0x03, 0xc1, 0x2b, 0x44, 0x24, 0x28,
            0xc3,
        ];
        let actual = execute_fixed(&MUTATED, input).unwrap().value;
        assert_ne!(actual, reference, "R230_OPCODE_MUTANT_UNDETECTED");
        println!("R230_OPCODE_MUTANT_FIRST_DIFFERENCE");
    }
}
