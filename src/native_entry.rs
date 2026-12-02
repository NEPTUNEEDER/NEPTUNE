//! R230: execute only two hardcoded, independently authored leaf x86-64 fixtures.
//!
//! This deliberately does not accept PE bytes, image entry RVAs, external input
//! code, Xbox services, imports, TLS or guest exceptions. No general JIT API.
//! The raw leaf instructions do not modify nonvolatile registers or RSP.
//!
//! W^X lifecycle: VirtualAlloc(RW) -> copy -> VirtualProtect(RX) ->
//! FlushInstructionCache -> direct Win64 ABI call -> VirtualFree(MEM_RELEASE).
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

fn execute_fixed(code: &'static [u8], args: [u32; 5]) -> io::Result<EntryObservation> {
    // Only hardcoded, reviewed bytes are ever passed to this private function.
    let region = Allocation::new(code.len())?;
    let address = region.address.as_ptr();
    let before = protection(address)?;
    if before != PAGE_READWRITE {
        return Err(io::Error::other("R230_UNEXPECTED_INITIAL_PROTECTION"));
    }
    // SAFETY: region owns at least code.len() RW bytes, code points to static source.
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
    // SAFETY: only two fixed, original, statically audited leaf probes are invoked.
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

#[cfg(test)]
mod tests {
    use super::*;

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
