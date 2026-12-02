//! R264: private Windows virtual-address reservation for original inert fixtures.
//! Not a PE loader. Never copies title bytes, creates executable pages or calls guest code.
//! A reservation is an owner; drop or release frees the exact original base.
//! See Microsoft VirtualAlloc, VirtualFree and VirtualQuery (Win32).
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

use crate::image_map::{
    MAX_SPARSE_SECTIONS, MAX_SYNTHETIC_IMAGE, SparseImagePlan, plan_read_only_image_layout,
};
use std::{
    collections::BTreeSet,
    ffi::c_void,
    io,
    io::Cursor,
    mem::{MaybeUninit, size_of},
    ptr::{self, NonNull},
};

pub const PAGE_SIZE: usize = 4096;
pub const PAGE_READONLY: u32 = 0x02;
const PAGE_NOACCESS: u32 = 0x01;
const PAGE_READWRITE: u32 = 0x04;
pub const MEM_COMMIT: u32 = 0x1000;
pub const MEM_RESERVE: u32 = 0x2000;
const MEM_FREE: u32 = 0x10000;
const MEM_RELEASE: u32 = 0x8000;
const MAX_RESERVATION: usize = 1024 * 1024 * 1024;
const MAX_COMMIT_BUDGET: usize = 16 * 1024 * 1024;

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
    fn VirtualAlloc(base: *mut c_void, len: usize, flags: u32, protect: u32) -> *mut c_void;
    fn VirtualFree(base: *mut c_void, len: usize, flags: u32) -> i32;
    fn VirtualProtect(base: *mut c_void, len: usize, protect: u32, old: *mut u32) -> i32;
    fn VirtualQuery(base: *const c_void, info: *mut MemoryBasicInformation, len: usize) -> usize;
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct VmPageState {
    pub state: u32,
    pub protection: u32,
    pub is_owned: bool,
}

fn invalid(msg: &'static str) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidInput, msg)
}
fn vm_query(base: *const c_void) -> io::Result<MemoryBasicInformation> {
    let mut info = MaybeUninit::<MemoryBasicInformation>::uninit();
    // SAFETY: valid pointer to a full sized output buffer. Windows only reads
    // the supplied virtual address; the pointed-to page need not be committed.
    let got = unsafe { VirtualQuery(base, info.as_mut_ptr(), size_of::<MemoryBasicInformation>()) };
    if got != size_of::<MemoryBasicInformation>() {
        return Err(io::Error::last_os_error());
    }
    // SAFETY: VirtualQuery filled the whole output record.
    Ok(unsafe { info.assume_init() })
}
fn addr(base: NonNull<u8>, offset: usize) -> io::Result<*mut c_void> {
    (base.as_ptr() as usize)
        .checked_add(offset)
        .map(|v| v as *mut c_void)
        .ok_or_else(|| invalid("R264_ADDRESS_OVERFLOW"))
}

/// Owns one reserved virtual address range. It contains no guest code or bytes.
/// Deliberately not Send/Sync: all page mutations belong to this one owner.
pub struct SparseReservation {
    base: NonNull<u8>,
    image_bytes: usize,
    header_pages: usize,
    plan: SparseImagePlan,
    budget_bytes: usize,
    committed: BTreeSet<usize>,
    live: bool,
    poisoned: bool,
}

impl SparseReservation {
    /// Reject invalid or unbounded plans *before* asking the OS to reserve.
    /// R264 only supports synthetic page-aligned section starts.
    pub fn new(plan: &SparseImagePlan, budget_bytes: usize) -> io::Result<Self> {
        let image_bytes = plan.image_bytes as usize;
        if image_bytes == 0
            || image_bytes > MAX_RESERVATION
            || !image_bytes.is_multiple_of(PAGE_SIZE)
        {
            return Err(invalid("R264_IMAGE_RANGE"));
        }
        if budget_bytes == 0
            || budget_bytes > MAX_COMMIT_BUDGET
            || !budget_bytes.is_multiple_of(PAGE_SIZE)
        {
            return Err(invalid("R264_COMMIT_BUDGET"));
        }
        if plan.header_bytes == 0
            || plan.header_bytes > 1024 * 1024
            || plan.header_bytes as usize > image_bytes
            || plan.sections.len() > MAX_SPARSE_SECTIONS
        {
            return Err(invalid("R264_HEADER_OR_SECTION_LIMIT"));
        }
        let header_pages = (plan.header_bytes as usize)
            .checked_add(PAGE_SIZE - 1)
            .ok_or_else(|| invalid("R264_HEADER_OVERFLOW"))?
            / PAGE_SIZE
            * PAGE_SIZE;
        let mut sections: Vec<(usize, usize)> = Vec::with_capacity(plan.sections.len());
        for section in &plan.sections {
            let start = section.virtual_rva as usize;
            let size = section.virtual_bytes as usize;
            let end = start
                .checked_add(size)
                .ok_or_else(|| invalid("R264_SECTION_OVERFLOW"))?;
            if start < header_pages
                || !start.is_multiple_of(PAGE_SIZE)
                || size == 0
                || end > image_bytes
            {
                return Err(invalid("R264_SECTION_BOUNDS_OR_ALIGNMENT"));
            }
            for &(prior_start, prior_end) in &sections {
                if start < prior_end && prior_start < end {
                    return Err(invalid("R264_SECTION_OVERLAP"));
                }
            }
            sections.push((start, end));
        }
        // SAFETY: Windows reserves virtual address space but commits no pages.
        // PAGE_NOACCESS is valid for MEM_RESERVE.
        let ptr = unsafe { VirtualAlloc(ptr::null_mut(), image_bytes, MEM_RESERVE, PAGE_NOACCESS) };
        let base = NonNull::new(ptr.cast::<u8>()).ok_or_else(io::Error::last_os_error)?;
        let owner = Self {
            base,
            image_bytes,
            header_pages,
            plan: plan.clone(),
            budget_bytes,
            committed: BTreeSet::new(),
            live: true,
            poisoned: false,
        };
        let initial = owner.observe(0)?;
        if initial.state != MEM_RESERVE || !initial.is_owned {
            return Err(io::Error::other("R264_RESERVATION_IDENTITY_DRIFT"));
        }
        Ok(owner)
    }

    pub fn committed_bytes(&self) -> usize {
        self.committed.len() * PAGE_SIZE
    }

    pub fn observe(&self, rva: u32) -> io::Result<VmPageState> {
        if !self.live || rva as usize >= self.image_bytes {
            return Err(invalid("R264_RELEASED_OR_OUT_OF_BOUNDS"));
        }
        let address = addr(self.base, rva as usize)?;
        let info = vm_query(address)?;
        Ok(VmPageState {
            state: info.state,
            protection: info.protect,
            is_owned: info.allocation_base == self.base.as_ptr().cast(),
        })
    }

    fn allowed(&self, offset: usize) -> bool {
        offset < self.header_pages
            || self.plan.sections.iter().any(|s| {
                let start = s.virtual_rva as usize;
                start <= offset && offset < start + s.virtual_bytes as usize
            })
    }

    /// Preflight all requests before committing any page. A failed preflight
    /// changes no memory. An unexpected OS failure releases the whole owner.
    pub fn commit_pages(&mut self, rvas: &[u32]) -> io::Result<()> {
        if !self.live || self.poisoned {
            return Err(invalid("R264_RELEASED_OR_POISONED_OWNER"));
        }
        let pending = self.preflight_requests(rvas)?;
        for &offset in &pending {
            let result = self.commit_one(offset, None);
            if let Err(err) = result {
                self.poison_and_release();
                return Err(err);
            }
            self.committed.insert(offset);
        }
        Ok(())
    }

    fn preflight_requests(&self, rvas: &[u32]) -> io::Result<BTreeSet<usize>> {
        if !self.live || self.poisoned {
            return Err(invalid("R264_RELEASED_OR_POISONED_OWNER"));
        }
        let mut pending = BTreeSet::new();
        for &rva in rvas {
            let offset = rva as usize;
            if !offset.is_multiple_of(PAGE_SIZE)
                || offset >= self.image_bytes
                || !self.allowed(offset)
            {
                return Err(invalid("R264_PAGE_NOT_ADMITTED"));
            }
            if self.committed.contains(&offset) || !pending.insert(offset) {
                return Err(io::Error::new(
                    io::ErrorKind::AlreadyExists,
                    "R264_DUPLICATE_PAGE",
                ));
            }
        }
        let new_bytes = pending
            .len()
            .checked_mul(PAGE_SIZE)
            .and_then(|bytes| self.committed_bytes().checked_add(bytes))
            .ok_or_else(|| invalid("R264_BUDGET_OVERFLOW"))?;
        if new_bytes > self.budget_bytes {
            return Err(invalid("R264_BUDGET_EXHAUSTED"));
        }
        Ok(pending)
    }

    // An OS mutation failure leaves the reservation unusable. If VirtualFree
    // itself fails, Drop retries but no caller may commit another page.
    fn poison_and_release(&mut self) {
        self.poisoned = true;
        // SAFETY: this is the original base of our private live reservation.
        if unsafe { VirtualFree(self.base.as_ptr().cast(), 0, MEM_RELEASE) } != 0 {
            self.live = false;
            self.committed.clear();
        }
    }

    /// Materialize only selected original synthetic PE pages. Reparse the
    /// exact input to bind section metadata before any Win32 page mutation.
    /// This is a data-only test seam, not a title loader or guest entry path.
    pub fn commit_fixture_pages(&mut self, fixture: &[u8], rvas: &[u32]) -> io::Result<()> {
        if !self.live || self.poisoned {
            return Err(invalid("R266_OWNER_NOT_AVAILABLE"));
        }
        if fixture.len() > MAX_SYNTHETIC_IMAGE {
            return Err(invalid("R266_SYNTHETIC_FILE_TOO_LARGE"));
        }
        let observed = plan_read_only_image_layout(&mut Cursor::new(fixture), fixture.len() as u64)
            .map_err(|_| invalid("R266_INVALID_PE32PLUS_SOURCE"))?;
        if observed != self.plan {
            return Err(invalid("R266_SOURCE_PLAN_MISMATCH"));
        }
        // Reject duplicates, holes, alignment and budget before committing.
        let pending = self.preflight_requests(rvas)?;
        for &offset in &pending {
            let page = self.render_fixture_page(fixture, offset);
            if let Err(err) = self.commit_one(offset, Some(&page)) {
                self.poison_and_release();
                return Err(err);
            }
            self.committed.insert(offset);
        }
        Ok(())
    }

    fn render_fixture_page(&self, fixture: &[u8], offset: usize) -> [u8; PAGE_SIZE] {
        let mut page = [0u8; PAGE_SIZE];
        let end = offset + PAGE_SIZE;
        let header_end = self.plan.header_bytes as usize;
        if offset < header_end {
            let copy_end = end.min(header_end);
            page[..copy_end - offset].copy_from_slice(&fixture[offset..copy_end]);
        }
        for section in &self.plan.sections {
            if section.raw_bytes == 0 {
                continue;
            }
            let start = section.virtual_rva as usize;
            let raw_end = start + section.raw_bytes as usize;
            let overlap_start = offset.max(start);
            let overlap_end = end.min(raw_end);
            if overlap_start >= overlap_end {
                continue;
            }
            let raw_offset = section.raw_offset as usize + overlap_start - start;
            let count = overlap_end - overlap_start;
            // SAFETY BY PRECONDITION: the re-parsed R262 plan has exactly
            // this original section, and proves raw_offset + count <= file len.
            page[overlap_start - offset..overlap_end - offset]
                .copy_from_slice(&fixture[raw_offset..raw_offset + count]);
        }
        page
    }

    /// Copy exactly one owned, committed read-only 4KiB page into a caller
    /// value. No raw pointer or executable address is returned.
    pub fn read_page(&self, rva: u32) -> io::Result<[u8; PAGE_SIZE]> {
        let offset = rva as usize;
        if !self.live
            || self.poisoned
            || !offset.is_multiple_of(PAGE_SIZE)
            || !self.committed.contains(&offset)
        {
            return Err(invalid("R266_READ_NOT_COMMITTED"));
        }
        let state = self.observe(rva)?;
        if !state.is_owned || state.state != MEM_COMMIT || state.protection != PAGE_READONLY {
            return Err(io::Error::other("R266_READ_PAGE_STATE_DRIFT"));
        }
        let mut copy = [0u8; PAGE_SIZE];
        // SAFETY: VirtualQuery confirms a complete committed RO page; this
        // object uniquely owns its allocation and has not been released.
        unsafe {
            ptr::copy_nonoverlapping(
                addr(self.base, offset)?.cast::<u8>(),
                copy.as_mut_ptr(),
                PAGE_SIZE,
            );
        }
        Ok(copy)
    }

    fn commit_one(&self, offset: usize, data: Option<&[u8; PAGE_SIZE]>) -> io::Result<()> {
        let address = addr(self.base, offset)?;
        let before = vm_query(address)?;
        if before.allocation_base != self.base.as_ptr().cast() || before.state != MEM_RESERVE {
            return Err(io::Error::other("R264_PAGE_NOT_RESERVED"));
        }
        // SAFETY: page lies within a reservation owned by this object. Commit
        // one 4KiB page in RW, then remove write access before returning.
        let committed = unsafe { VirtualAlloc(address, PAGE_SIZE, MEM_COMMIT, PAGE_READWRITE) };
        if committed != address {
            return Err(io::Error::last_os_error());
        }
        let writable = vm_query(address)?;
        if writable.state != MEM_COMMIT
            || writable.protect != PAGE_READWRITE
            || writable.allocation_base != self.base.as_ptr().cast()
        {
            return Err(io::Error::other("R264_WRITABLE_IDENTITY_DRIFT"));
        }
        if let Some(data) = data {
            // SAFETY: this owner holds an entire committed RW 4096-byte page.
            // The source is a separate immutable stack buffer of equal length.
            unsafe { ptr::copy_nonoverlapping(data.as_ptr(), address.cast(), PAGE_SIZE) };
        }
        let mut prior = 0u32;
        // SAFETY: the committed page is owned and writable, never executable.
        if unsafe { VirtualProtect(address, PAGE_SIZE, PAGE_READONLY, &mut prior) } == 0 {
            return Err(io::Error::last_os_error());
        }
        let readonly = vm_query(address)?;
        if prior != PAGE_READWRITE
            || readonly.protect != PAGE_READONLY
            || readonly.state != MEM_COMMIT
            || readonly.allocation_base != self.base.as_ptr().cast()
        {
            return Err(io::Error::other("R264_READONLY_TRANSITION_DRIFT"));
        }
        Ok(())
    }

    /// Safe read of a confirmed read-only committed page's first byte.
    pub fn read_zero(&self, rva: u32) -> io::Result<u8> {
        let offset = rva as usize;
        if !self.live || self.poisoned || !self.committed.contains(&offset) {
            return Err(invalid("R264_READ_UNCOMMITTED"));
        }
        let state = self.observe(rva)?;
        if !state.is_owned || state.state != MEM_COMMIT || state.protection != PAGE_READONLY {
            return Err(io::Error::other("R264_READ_PROTECTION_DRIFT"));
        }
        let address = addr(self.base, offset)?.cast::<u8>();
        // SAFETY: this exact page was just checked to be owned, committed and
        // readable. No other owner can mutate or free the reservation.
        Ok(unsafe { ptr::read(address) })
    }

    pub fn release(mut self) -> io::Result<bool> {
        if !self.live {
            return Err(invalid("R264_ALREADY_RELEASED"));
        }
        let base = self.base.as_ptr().cast();
        // SAFETY: MEM_RELEASE requires the exact original reservation base and
        // a zero length, regardless of which pages have been committed.
        if unsafe { VirtualFree(base, 0, MEM_RELEASE) } == 0 {
            return Err(io::Error::last_os_error());
        }
        self.live = false;
        self.committed.clear();
        // After successful VirtualFree the previous pointer is only observed,
        // never dereferenced. MEM_FREE is a read-only OS state observation.
        Ok(vm_query(base)?.state == MEM_FREE)
    }
}

impl Drop for SparseReservation {
    fn drop(&mut self) {
        if self.live {
            // SAFETY: private reservation is not shared. Best-effort cleanup
            // after an error; do not claim cleanup success from Drop alone.
            unsafe { VirtualFree(self.base.as_ptr().cast(), 0, MEM_RELEASE) };
        }
    }
}

#[cfg(test)]
mod internal_tests {
    use super::*;
    use crate::image_map::SparseSection;

    #[test]
    fn r264_os_late_failure_poison_releases_entire_reservation() {
        let plan = SparseImagePlan {
            image_bytes: 0x4000,
            header_bytes: 0x200,
            entry_rva: 0x1000,
            raw_section_bytes: 0x200,
            zero_or_gap_bytes: 0x3c00,
            sections: vec![SparseSection {
                virtual_rva: 0x1000,
                virtual_bytes: 0x200,
                raw_offset: 0x200,
                raw_bytes: 0x200,
            }],
        };
        let mut owner = SparseReservation::new(&plan, 2 * PAGE_SIZE).unwrap();
        // Create real Win32 state drift from within the private test seam:
        // the OS has committed a page, but the owner's set does not know yet.
        // The first page in this batch commits; the second must fail because
        // VirtualQuery sees MEM_COMMIT rather than MEM_RESERVE.
        owner.commit_one(0x1000, None).unwrap();
        assert_eq!(owner.observe(0x1000).unwrap().state, MEM_COMMIT);
        assert_eq!(owner.committed_bytes(), 0);
        let failed = owner.commit_pages(&[0, 0x1000]);
        assert!(failed.is_err(), "R264_EXPECTED_OS_STATE_DRIFT");
        assert!(owner.poisoned, "R264_OWNER_NOT_POISONED");
        assert!(!owner.live, "R264_PARTIAL_OWNER_STILL_LIVE");
        assert_eq!(owner.committed_bytes(), 0);
        assert!(
            owner.observe(0).is_err(),
            "R264_RELEASED_OWNER_QUERY_ALLOWED"
        );
        assert!(
            owner.commit_pages(&[0]).is_err(),
            "R264_RELEASED_OWNER_REUSED"
        );
        println!("R264_OS_LATE_FAILURE_FULL_RELEASE_PASS guest_executed=0");
    }
}
