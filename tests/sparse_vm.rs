#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

// R264 synthetic virtual-memory ownership tests. Never execute guest bytes.
use neptune_pe::image_map::{SparseImagePlan, SparseSection};
use neptune_pe::sparse_vm::{MEM_COMMIT, MEM_RESERVE, PAGE_READONLY, PAGE_SIZE, SparseReservation};

fn plan() -> SparseImagePlan {
    SparseImagePlan {
        image_bytes: 0x0c00_0000, // 192 MiB sparse virtual address range
        header_bytes: 0x200,
        entry_rva: 0x1000,
        raw_section_bytes: 0x200,
        zero_or_gap_bytes: 0x0c00_0000 - 0x400,
        sections: vec![
            SparseSection {
                virtual_rva: 0x1000,
                virtual_bytes: 0x200,
                raw_offset: 0x200,
                raw_bytes: 0x200,
            },
            SparseSection {
                virtual_rva: 0x0010_0000,
                virtual_bytes: 0x0b00_0000,
                raw_offset: 0,
                raw_bytes: 0,
            },
        ],
    }
}

#[test]
fn r264_reserve_192m_commit_8k_prove_virtualquery() {
    let mut reservation = SparseReservation::new(&plan(), 2 * PAGE_SIZE).unwrap();
    assert_eq!(reservation.committed_bytes(), 0);
    let first = reservation.observe(0).unwrap();
    assert_eq!(first.state, MEM_RESERVE);
    assert!(first.is_owned);
    let second = reservation.observe(0x0010_0000).unwrap();
    assert_eq!(second.state, MEM_RESERVE);
    assert!(second.is_owned);
    reservation.commit_pages(&[0, 0x1000]).unwrap();
    assert_eq!(reservation.committed_bytes(), 2 * PAGE_SIZE);
    for rva in [0, 0x1000] {
        let page = reservation.observe(rva).unwrap();
        assert_eq!(page.state, MEM_COMMIT);
        assert_eq!(page.protection, PAGE_READONLY);
        assert!(page.is_owned);
        assert_eq!(reservation.read_zero(rva).unwrap(), 0);
    }
    assert_eq!(reservation.observe(0x2000).unwrap().state, MEM_RESERVE);
    assert_eq!(reservation.observe(0x0010_0000).unwrap().state, MEM_RESERVE);
    assert!(reservation.release().unwrap());
    println!("R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192");
}

#[test]
fn r264_preflight_rejects_six_bad_page_requests_without_mutation() {
    let mut r = SparseReservation::new(&plan(), 2 * PAGE_SIZE).unwrap();
    let cases = [
        vec![0, 0],
        vec![0, 0x2000],              // gap, first must not commit
        vec![0x1001],                 // not page-aligned
        vec![0x0c00_0000],            // out of bounds
        vec![0, 0x1000, 0x0010_0000], // over budget
        vec![0xffff_f000],            // far outside reservation
    ];
    for (i, pages) in cases.iter().enumerate() {
        assert!(r.commit_pages(pages).is_err(), "R264_ACCEPTED_{i}");
        assert_eq!(r.committed_bytes(), 0, "R264_PARTIAL_MUTATION_{i}");
        assert_eq!(r.observe(0).unwrap().state, MEM_RESERVE);
    }
    r.commit_pages(&[0]).unwrap();
    assert!(r.commit_pages(&[0]).is_err());
    assert_eq!(r.committed_bytes(), PAGE_SIZE);
    assert_eq!(r.observe(0x1000).unwrap().state, MEM_RESERVE);
    r.release().unwrap();
    println!("R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7");
}

#[test]
fn r264_rejects_invalid_layouts_and_budget_before_virtualalloc() {
    let mut invalid = plan();
    invalid.sections[1].virtual_rva = 0x1000; // overlap
    assert!(SparseReservation::new(&invalid, PAGE_SIZE).is_err());
    let mut invalid = plan();
    invalid.sections[1].virtual_rva = 0x0b00_0000; // end > image
    assert!(SparseReservation::new(&invalid, PAGE_SIZE).is_err());
    assert!(SparseReservation::new(&plan(), 0).is_err());
    assert!(SparseReservation::new(&plan(), 17 * 1024 * 1024).is_err());
    let mut invalid = plan();
    invalid.image_bytes = u32::MAX; // not aligned, over virtual bound
    assert!(SparseReservation::new(&invalid, PAGE_SIZE).is_err());
    println!("R264_MALFORMED_RESERVATION_REJECTED cases=5");
}

#[test]
fn r264_repeated_private_reservation_release_no_guest_execution() {
    for i in 0..32 {
        let mut r = SparseReservation::new(&plan(), PAGE_SIZE).unwrap();
        r.commit_pages(&[0x1000]).unwrap();
        assert_eq!(r.read_zero(0x1000).unwrap(), 0, "R264_ZERO_FILL_{i}");
        assert_eq!(r.committed_bytes(), PAGE_SIZE);
        assert!(r.release().unwrap(), "R264_VIRTUALFREE_{i}");
    }
    println!("R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0");
}
