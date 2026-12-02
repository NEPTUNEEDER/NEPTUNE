#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

// R266 original PE32+ synthetic only. Native Win32 data pages, never guest execution.
use neptune_pe::image_map::{SparseImagePlan, plan_read_only_image_layout};
use neptune_pe::sparse_vm::{MEM_COMMIT, MEM_RESERVE, PAGE_READONLY, PAGE_SIZE, SparseReservation};
use std::io::Cursor;

fn w16(b: &mut [u8], at: usize, n: u16) {
    b[at..at + 2].copy_from_slice(&n.to_le_bytes());
}
fn w32(b: &mut [u8], at: usize, n: u32) {
    b[at..at + 4].copy_from_slice(&n.to_le_bytes());
}
fn w64(b: &mut [u8], at: usize, n: u64) {
    b[at..at + 8].copy_from_slice(&n.to_le_bytes());
}

// Original deterministic PE32+ metadata: 1KiB file, 192MiB virtual layout.
// .text is treated strictly as inert byte data, not executable machine code.
fn fixture() -> Vec<u8> {
    let mut b = vec![0u8; 0x400];
    b[0..2].copy_from_slice(b"MZ");
    w32(&mut b, 0x3c, 0x80);
    b[0x80..0x84].copy_from_slice(b"PE\0\0");
    w16(&mut b, 0x84, 0x8664);
    w16(&mut b, 0x86, 2);
    w16(&mut b, 0x94, 0xf0);
    w16(&mut b, 0x98, 0x20b);
    w32(&mut b, 0x98 + 16, 0x1000);
    w64(&mut b, 0x98 + 24, 0x1_4000_0000);
    w32(&mut b, 0x98 + 32, 0x1000);
    w32(&mut b, 0x98 + 36, 0x200);
    w32(&mut b, 0x98 + 56, 0x0c00_0000);
    w32(&mut b, 0x98 + 60, 0x200);
    b[0x188..0x18d].copy_from_slice(b".text");
    w32(&mut b, 0x188 + 8, 0x200);
    w32(&mut b, 0x188 + 12, 0x1000);
    w32(&mut b, 0x188 + 16, 0x200);
    w32(&mut b, 0x188 + 20, 0x200);
    b[0x1b0..0x1b4].copy_from_slice(b".bss");
    w32(&mut b, 0x1b0 + 8, 0x0b00_0000);
    w32(&mut b, 0x1b0 + 12, 0x0010_0000);
    for (i, byte) in b[0x200..].iter_mut().enumerate() {
        *byte = (i as u8).wrapping_mul(37).wrapping_add(11);
    }
    b
}
fn make_plan(bytes: &[u8]) -> SparseImagePlan {
    plan_read_only_image_layout(&mut Cursor::new(bytes), bytes.len() as u64).unwrap()
}

#[test]
fn r266_native_file_to_private_ro_pages_exact_bytes() {
    let bytes = fixture();
    let plan = make_plan(&bytes);
    let mut vm = SparseReservation::new(&plan, 3 * PAGE_SIZE).unwrap();
    assert_eq!(vm.committed_bytes(), 0);
    vm.commit_fixture_pages(&bytes, &[0x1000, 0, 0x0010_0000])
        .unwrap();
    assert_eq!(vm.committed_bytes(), 3 * PAGE_SIZE);
    let header = vm.read_page(0).unwrap();
    assert_eq!(
        &header[..0x200],
        &bytes[..0x200],
        "R266_HEADER_FIRST_DIFFERENCE"
    );
    assert!(
        header[0x200..].iter().all(|x| *x == 0),
        "R266_HEADER_ZERO_TAIL"
    );
    let raw = vm.read_page(0x1000).unwrap();
    assert_eq!(
        &raw[..0x200],
        &bytes[0x200..0x400],
        "R266_RAW_FIRST_DIFFERENCE"
    );
    assert!(raw[0x200..].iter().all(|x| *x == 0), "R266_RAW_ZERO_TAIL");
    assert!(
        vm.read_page(0x0010_0000).unwrap().iter().all(|x| *x == 0),
        "R266_BSS_NONZERO"
    );
    for at in [0, 0x1000, 0x0010_0000] {
        let state = vm.observe(at).unwrap();
        assert!(state.is_owned);
        assert_eq!(state.state, MEM_COMMIT);
        assert_eq!(state.protection, PAGE_READONLY);
    }
    for at in [0x2000, 0x0010_1000] {
        assert_eq!(vm.observe(at).unwrap().state, MEM_RESERVE);
        assert!(vm.read_page(at).is_err(), "R266_UNCOMMITTED_READ_ACCEPTED");
    }
    assert!(vm.release().unwrap());
    println!(
        "R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0"
    );
}

#[test]
fn r266_truncated_or_mutated_fixture_rejected_before_os_commit() {
    let bytes = fixture();
    let plan = make_plan(&bytes);
    let mut vm = SparseReservation::new(&plan, PAGE_SIZE).unwrap();
    let mut altered = bytes.clone();
    altered[0x98 + 56] ^= 1; // invalid size and metadata mismatch
    let mut moved = bytes.clone();
    w32(&mut moved, 0x188 + 20, 0); // raw span is invalid
    let mut size = bytes.clone();
    w32(&mut size, 0x188 + 16, 0x400); // file overrun
    let bad = [
        bytes[..0x3ff].to_vec(),
        altered,
        moved,
        size,
        vec![0u8; 0x400], // no PE magic
    ];
    for (i, corrupted) in bad.iter().enumerate() {
        assert!(
            vm.commit_fixture_pages(corrupted, &[0]).is_err(),
            "R266_BAD_FIXTURE_ACCEPTED_{i}"
        );
        assert_eq!(vm.committed_bytes(), 0, "R266_PARTIAL_FILE_COMMIT_{i}");
        assert_eq!(vm.observe(0).unwrap().state, MEM_RESERVE);
    }
    assert!(vm.release().unwrap());
    println!("R266_FILE_METADATA_NEGATIVES_PASS cases=5");
}

#[test]
fn r266_page_preflight_is_atomic_and_budget_bounded() {
    let b = fixture();
    let p = make_plan(&b);
    let mut vm = SparseReservation::new(&p, 2 * PAGE_SIZE).unwrap();
    for pages in [
        vec![0, 0x1000, 0x0010_0000], // exceeds exact committed budget
        vec![0, 0x2000],              // virtual gap
        vec![0, 0],                   // repeated page
        vec![0, 0x1001],              // unaligned
        vec![0x0c00_0000],            // out of reservation
    ] {
        assert!(vm.commit_fixture_pages(&b, &pages).is_err());
        assert_eq!(vm.committed_bytes(), 0);
        assert_eq!(vm.observe(0).unwrap().state, MEM_RESERVE);
    }
    vm.commit_fixture_pages(&b, &[0, 0x1000]).unwrap();
    let first = vm.read_page(0).unwrap();
    assert!(vm.commit_fixture_pages(&b, &[0]).is_err());
    assert!(vm.commit_fixture_pages(&b, &[0x0010_0000]).is_err());
    assert_eq!(vm.read_page(0).unwrap(), first);
    assert_eq!(vm.committed_bytes(), 2 * PAGE_SIZE);
    assert!(vm.release().unwrap());
    println!("R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7");
}

#[test]
fn r266_64_repeated_native_copy_release_cycles() {
    let b = fixture();
    let p = make_plan(&b);
    for i in 0..64 {
        let mut vm = SparseReservation::new(&p, 2 * PAGE_SIZE).unwrap();
        vm.commit_fixture_pages(&b, &[0, 0x1000]).unwrap();
        assert_eq!(
            &vm.read_page(0x1000).unwrap()[..512],
            &b[0x200..],
            "R266_RAW_LOOP_{i}"
        );
        assert!(vm.release().unwrap(), "R266_RELEASE_{i}");
    }
    println!("R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0");
}
