//! R896: isolated ACCC/FSPX parser and owner-local specimen gate.
//! Derived from the GPL-3.0 Darner FSPX layout. No game data is embedded.
use larp_shader::{Container, FourCC, HwStage, ShaderError, native_programs};
use larp_shader::native::StageIo;

fn synthetic_fspx() -> Vec<u8> {
    let mut packet = vec![0u8; 0x1c];
    packet[0x0c..0x0e].copy_from_slice(&8u16.to_le_bytes());
    packet[0x0e..0x10].copy_from_slice(&8u16.to_le_bytes());
    packet[0x10..0x12].copy_from_slice(&1u16.to_le_bytes());
    packet[0x14..0x18].copy_from_slice(&0u32.to_le_bytes());
    packet[0x18..0x1c].copy_from_slice(&0x8cu32.to_le_bytes());
    let code = 0xBF81_0000u32.to_le_bytes();
    let mut meta = vec![0u8; 0x18 + 32];
    meta[0..4].copy_from_slice(&0x403u32.to_le_bytes());
    meta[8..12].copy_from_slice(&1u32.to_le_bytes());
    meta[0x18] = 0x43;
    let entries: [(u32, &[u8]); 3] = [(0, &packet), (6, &code), (7, &meta)];
    let mut blob = b"FSPX".to_vec();
    blob.extend_from_slice(&1u32.to_le_bytes());
    blob.extend_from_slice(&(entries.len() as u32).to_le_bytes());
    blob.extend_from_slice(&0u32.to_le_bytes());
    let mut off = 0x10 + 16 * entries.len();
    for (kind, data) in entries {
        for value in [kind, off as u32, data.len() as u32, 0] {
            blob.extend_from_slice(&value.to_le_bytes());
        }
        off += data.len();
    }
    for (_, data) in entries { blob.extend_from_slice(data); }
    let size = blob.len() as u32;
    blob[0x0c..0x10].copy_from_slice(&size.to_le_bytes());
    blob
}

#[test]
fn r896_fspx_recognized_without_xdat() {
    let programs = native_programs(&synthetic_fspx()).unwrap();
    assert_eq!(programs.len(), 1);
    let p = &programs[0];
    assert_eq!(p.stage, HwStage::Cs);
    assert_eq!(p.code, 0xBF81_0000u32.to_le_bytes());
    assert!(p.wave64);
    assert_eq!(p.io, StageIo::Cs(larp_shader::native::ComputeIo {
        rsrc2: 0x8c, threads: [8, 8, 1],
    }));
}

#[test]
fn r896_malformed_fspx_rejected_without_panic() {
    let bytes = synthetic_fspx();
    for truncate in 4..bytes.len() {
        let _ = native_programs(&bytes[..truncate]);
    }
    let mut bad = bytes.clone();
    bad[4..8].copy_from_slice(&2u32.to_le_bytes());
    assert!(native_programs(&bad).is_err(), "unknown version must fail");
    bad = bytes.clone();
    bad[8..12].copy_from_slice(&65u32.to_le_bytes());
    assert!(native_programs(&bad).is_err(), "unbounded directory must fail");
    bad = bytes.clone();
    bad[0x14..0x18].copy_from_slice(&u32::MAX.to_le_bytes());
    assert!(native_programs(&bad).is_err(), "out of range entry must fail");
    bad = bytes.clone();
    let packet_len = 0x1cusize;
    let code_len = 4usize;
    let meta_start = 0x10 + 16 * 3 + packet_len + code_len;
    bad[meta_start + 8..meta_start + 12].copy_from_slice(&100u32.to_le_bytes());
    assert!(native_programs(&bad).is_err(), "code size disagreement must fail");
    assert!(native_programs(b"").unwrap().is_empty(), "old PC layout fallback must stay empty");
    assert_eq!(larp_shader::ShaderError::Malformed("truncated"), ShaderError::Malformed("truncated"));
}

#[test]
#[ignore = "requires owner-local R842 shader specimens; never publish them"]
fn r896_owner_29_fspx_specimens_translate() {
    let dir = std::env::var("R896_LAZARUS_DIR").expect("missing owner specimen directory");
    let mut parsed = 0usize;
    let mut translated = 0usize;
    let mut rejected = Vec::new();
    for file in std::fs::read_dir(dir).expect("specimen path unreadable") {
        let file = file.unwrap().path();
        if !file.file_name().unwrap().to_string_lossy().ends_with(".compute.cdxil") {
            continue;
        }
        let data = std::fs::read(&file).unwrap();
        let c = Container::parse(&data).unwrap();
        if c.part(FourCC::DXIL).is_some() {
            continue;
        }
        let accc = c.part(FourCC::ACCC).expect("no DXIL and no ACCC");
        let p = native_programs(accc.data).expect("FSPX native decode failed");
        assert_eq!(p.len(), 1);
        assert_eq!(p[0].stage, HwStage::Cs);
        assert!(!p[0].code.is_empty());
        parsed += 1;
        match larp_shader::emit::translate(&data) {
            Ok(shader) if !shader.dxil.is_empty() => translated += 1,
            Ok(_) => rejected.push("empty output"),
            Err(e) => {
                eprintln!("R896_TRANSLATION_ERROR={} ERROR={e}", file.file_name().unwrap().to_string_lossy());
                rejected.push("translation unsupported");
            },
        }
    }
    println!("R896_R842_FSPX_PARSED={parsed} TRANSLATED={translated} REJECTED={}", rejected.len());
    assert_eq!(parsed, 29, "R842 specimen count drift");
    assert_eq!(translated, 29, "FSPX translation coverage incomplete");
}