use std::{env, fs::File, io::Read, process::ExitCode};

use neptune_pe::{
    image_map::plan_read_only_image_layout,
    import_contract::{GapReason, ImportModuleFamily, audit_import_contracts},
    import_scan::{scan_first_hop_coverage, scan_import_names, scan_import_symbols},
    minidump::{MAX_DUMP_BYTES, parse_fault},
    reader::{InspectError, inspect_reader},
};

fn usage() {
    println!(
        "neptune-pe 0.1.0\nusage: neptune-pe inspect <path>\n       neptune-pe imports <path>\n       neptune-pe layout <path> (read-only sparse PE image metadata)\n       neptune-pe run-verified <path> (reviewed synthetic PE only)\n       neptune-pe run-import-verified <path> <a> <b> (reviewed synthetic IAT only)\n       neptune-pe run-ordinal-verified <path> <a> <b> (reviewed ordinal #77 only)\n       neptune-pe run-dual-verified <path> <a> <b> (two original synthetic imports)\n       neptune-pe run-pid-verified <path> <a> <b> (typed guest-to-host PID service)\n       neptune-pe run-win32-import-verified <path> (fixed kernel32 IAT only)\n       neptune-pe run-win32-two-verified <path> (two fixed kernel32 IAT entries)\n       neptune-pe run-win32-apiset-two-verified <path> (fixed public API-set PID/TID only)\n       neptune-pe symbols <path>\n       neptune-pe contracts <path> (read-only, never admits title execution)\n       neptune-pe coverage <path> (redacted per-module counts; read-only)\n       neptune-pe triage <path> (redacted host/HLE candidates; no execution)\n       neptune-pe first-hop <path> (redacted metadata; NEVER executes game)\n       neptune-pe first-uncovered <path> (redacted contract gap; read-only)\n       neptune-pe dump-fault <path> (read-only x64 MINIDUMP exception; never launches code)\n       neptune-pe probe-first-gap-host <path> (name presence only; NEVER executes guest)\n       neptune-pe probe-first-gap-apiset <path> (fixed OS loader contract; never runs guest)\n       neptune-pe probe-host-export <module> <symbol> <abi> (fixed Win32 probe)\n       neptune-pe --version\n       neptune-pe --help"
    );
}

#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
#[derive(Clone, Copy)]
enum VerifiedImportMode {
    Named,
    Ordinal,
    Dual,
    PidAdapter,
}

fn dump_fault(path: &std::ffi::OsStr) -> ExitCode {
    let file = match File::open(path) {
        Ok(file) => file,
        Err(_) => {
            eprintln!("R260_MINIDUMP_OPEN_FAILED");
            return ExitCode::from(1);
        }
    };
    let size = match file.metadata() {
        Ok(meta) => meta.len(),
        Err(_) => {
            eprintln!("R260_MINIDUMP_METADATA_FAILED");
            return ExitCode::from(1);
        }
    };
    if size == 0 || size > MAX_DUMP_BYTES {
        eprintln!("R260_MINIDUMP_LENGTH_REJECTED");
        return ExitCode::from(2);
    }
    let mut input = Vec::with_capacity(size as usize);
    if file
        .take(MAX_DUMP_BYTES + 1)
        .read_to_end(&mut input)
        .is_err()
        || input.len() as u64 != size
    {
        eprintln!("R260_MINIDUMP_CHANGED_OR_READ_FAILED");
        return ExitCode::from(2);
    }
    let report = match parse_fault(&input) {
        Ok(report) => report,
        Err(err) => {
            eprintln!("R260_MINIDUMP_REJECTED {err}");
            return ExitCode::from(2);
        }
    };
    println!("R260_MINIDUMP_VALIDATED=1");
    println!("R260_EXCEPTION_CODE=0x{:08x}", report.exception_code);
    println!("R260_EXCEPTION_FLAGS=0x{:08x}", report.exception_flags);
    match report.exception_parameter0 {
        Some(value) => println!("R260_EXCEPTION_PARAMETER0=0x{value:x}"),
        None => println!("R260_EXCEPTION_PARAMETER0=NONE"),
    }
    println!("R260_MODULE={}", report.module_name);
    println!("R260_MODULE_BASE=0x{:016x}", report.module_base);
    println!("R260_EXCEPTION_RIP=0x{:016x}", report.rip);
    println!("R260_MODULE_RVA=0x{:08x}", report.module_rva);
    println!("R260_MODULE_SIZE=0x{:x}", report.module_size);
    println!("R260_MODULE_PE_TIMESTAMP=0x{:08x}", report.module_timestamp);
    match report.pdb {
        Some(pdb) => {
            let guid_bytes: String = pdb.guid.iter().map(|b| format!("{b:02x}")).collect();
            println!("R260_RSDS_GUID_RAW={guid_bytes}");
            println!("R260_RSDS_AGE={}", pdb.age);
        }
        None => println!("R260_RSDS_UNAVAILABLE=1"),
    }
    println!("R260_CALLSTACK=UNKNOWN");
    println!("R260_GAME_EXECUTED=0");
    ExitCode::SUCCESS
}

fn main() -> ExitCode {
    let args: Vec<_> = env::args_os().skip(1).collect();
    if args.len() == 2 && args[0] == "dump-fault" {
        return dump_fault(&args[1]);
    }
    if args.len() == 1 && args[0] == "--version" {
        println!("neptune-pe 0.1.0");
        return ExitCode::SUCCESS;
    }
    if args.len() == 1 && args[0] == "--help" {
        usage();
        return ExitCode::SUCCESS;
    }
    if args.len() == 2 && args[0] == "run-verified" {
        #[cfg(all(target_os = "windows", target_arch = "x86_64"))]
        {
            return run_verified(&args[1]);
        }
        #[cfg(not(all(target_os = "windows", target_arch = "x86_64")))]
        {
            eprintln!("R247_NATIVE_PLATFORM_UNSUPPORTED");
            return ExitCode::from(2);
        }
    }
    if args.len() == 2 && args[0] == "run-win32-apiset-two-verified" {
        #[cfg(all(target_os = "windows", target_arch = "x86_64"))]
        {
            return run_win32_two_verified(&args[1], true);
        }
        #[cfg(not(all(target_os = "windows", target_arch = "x86_64")))]
        {
            eprintln!("R259_NATIVE_PLATFORM_UNSUPPORTED");
            return ExitCode::from(2);
        }
    }
    if args.len() == 2 && args[0] == "run-win32-two-verified" {
        #[cfg(all(target_os = "windows", target_arch = "x86_64"))]
        {
            return run_win32_two_verified(&args[1], false);
        }
        #[cfg(not(all(target_os = "windows", target_arch = "x86_64")))]
        {
            eprintln!("R251_NATIVE_PLATFORM_UNSUPPORTED");
            return ExitCode::from(2);
        }
    }
    if args.len() == 2 && args[0] == "run-win32-import-verified" {
        #[cfg(all(target_os = "windows", target_arch = "x86_64"))]
        {
            return run_win32_import_verified(&args[1]);
        }
        #[cfg(not(all(target_os = "windows", target_arch = "x86_64")))]
        {
            eprintln!("R250_NATIVE_PLATFORM_UNSUPPORTED");
            return ExitCode::from(2);
        }
    }
    if args.len() == 4
        && (args[0] == "run-import-verified"
            || args[0] == "run-ordinal-verified"
            || args[0] == "run-dual-verified"
            || args[0] == "run-pid-verified")
    {
        #[cfg(all(target_os = "windows", target_arch = "x86_64"))]
        {
            let mode = match args[0].to_str() {
                Some("run-import-verified") => VerifiedImportMode::Named,
                Some("run-ordinal-verified") => VerifiedImportMode::Ordinal,
                Some("run-dual-verified") => VerifiedImportMode::Dual,
                Some("run-pid-verified") => VerifiedImportMode::PidAdapter,
                _ => unreachable!(),
            };
            return run_import_verified(&args[1], &args[2], &args[3], mode);
        }
        #[cfg(not(all(target_os = "windows", target_arch = "x86_64")))]
        {
            eprintln!("R248_NATIVE_PLATFORM_UNSUPPORTED");
            return ExitCode::from(2);
        }
    }
    if args.len() == 4 && args[0] == "probe-host-export" {
        #[cfg(all(target_os = "windows", target_arch = "x86_64"))]
        {
            return probe_host_export_cli(&args[1], &args[2], &args[3]);
        }
        #[cfg(not(all(target_os = "windows", target_arch = "x86_64")))]
        {
            eprintln!("R249_NATIVE_PLATFORM_UNSUPPORTED");
            return ExitCode::from(2);
        }
    }
    if args.len() != 2
        || (args[0] != "inspect"
            && args[0] != "layout"
            && args[0] != "imports"
            && args[0] != "symbols"
            && args[0] != "contracts"
            && args[0] != "coverage"
            && args[0] != "triage"
            && args[0] != "first-hop"
            && args[0] != "first-uncovered"
            && args[0] != "probe-first-gap-host"
            && args[0] != "probe-first-gap-apiset")
    {
        usage();
        return ExitCode::from(2);
    }
    let mut file = match File::open(&args[1]) {
        Ok(file) => file,
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    };
    let length = match file.metadata() {
        Ok(metadata) => metadata.len(),
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    };
    if args[0] == "layout" {
        let plan = plan_read_only_image_layout(&mut file, length);
        match file.metadata() {
            Ok(metadata) if metadata.len() == length => {}
            Ok(_) => {
                eprintln!("read rejected: file size changed during sparse layout inspection");
                return ExitCode::from(2);
            }
            Err(err) => {
                eprintln!("read failed: {err}");
                return ExitCode::from(1);
            }
        }
        return match plan {
            Ok(p) => {
                println!("R262_IMAGE_BYTES={}", p.image_bytes);
                println!("R262_RAW_SECTION_BYTES={}", p.raw_section_bytes);
                println!("R262_ZERO_OR_GAP_BYTES={}", p.zero_or_gap_bytes);
                println!("R262_SECTION_COUNT={}", p.sections.len());
                println!("R262_IMAGE_MAPPED=0");
                println!("R262_GUEST_EXECUTED=0");
                println!("R262_BOOT_GATE=BLOCKED");
                println!("R262_SPARSE_LAYOUT_PASS");
                ExitCode::SUCCESS
            }
            Err(InspectError::Format(err)) => {
                eprintln!("read rejected: {err}");
                ExitCode::from(2)
            }
            Err(InspectError::Io(err)) => {
                eprintln!("read failed: {err}");
                ExitCode::from(1)
            }
        };
    }
    if args[0] == "probe-first-gap-host" {
        #[cfg(all(target_os = "windows", target_arch = "x86_64"))]
        {
            let result =
                neptune_pe::import_contract::probe_first_gap_host_presence(&mut file, length);
            match file.metadata() {
                Ok(metadata) if metadata.len() == length => {}
                Ok(_) => {
                    eprintln!("read rejected: file size changed during inspection");
                    return ExitCode::from(2);
                }
                Err(err) => {
                    eprintln!("read failed: {err}");
                    return ExitCode::from(1);
                }
            }
            return match result {
                Ok(probe) => {
                    match probe.first_gap {
                        Some(gap) => {
                            println!("R263_FIRST_MODULE_INDEX={}", gap.module_index);
                            println!("R263_FIRST_THUNK_INDEX={}", gap.thunk_index);
                        }
                        None => {
                            println!("R263_FIRST_MODULE_INDEX=NONE");
                            println!("R263_FIRST_THUNK_INDEX=NONE");
                        }
                    }
                    println!(
                        "R263_REVIEWED_SOURCE_MODULE={}",
                        u8::from(probe.reviewed_source_module)
                    );
                    println!(
                        "R263_KERNEL32_NAME_PRESENT={}",
                        u8::from(probe.kernel32_name_present)
                    );
                    println!("R263_GUEST_BOUND=0");
                    println!("R263_GUEST_EXECUTED=0");
                    println!("R263_BOOT_GATE=BLOCKED");
                    ExitCode::SUCCESS
                }
                Err(InspectError::Format(err)) => {
                    eprintln!("{err}");
                    ExitCode::from(2)
                }
                Err(InspectError::Io(err)) => {
                    eprintln!("read failed: {err}");
                    ExitCode::from(1)
                }
            };
        }
        #[cfg(not(all(target_os = "windows", target_arch = "x86_64")))]
        {
            eprintln!("R263_NATIVE_HOST_PROBE_UNSUPPORTED");
            return ExitCode::from(2);
        }
    }
    if args[0] == "probe-first-gap-apiset" {
        #[cfg(all(target_os = "windows", target_arch = "x86_64"))]
        {
            let result = neptune_pe::import_contract::probe_first_gap_apiset(&mut file, length);
            match file.metadata() {
                Ok(metadata) if metadata.len() == length => {}
                Ok(_) => {
                    eprintln!("read rejected: file size changed during API-set inspection");
                    return ExitCode::from(2);
                }
                Err(err) => {
                    eprintln!("read failed: {err}");
                    return ExitCode::from(1);
                }
            }
            return match result {
                Ok(probe) => {
                    match probe.first_gap {
                        Some(gap) => {
                            println!("R264_FIRST_MODULE_INDEX={}", gap.module_index);
                            println!("R264_FIRST_THUNK_INDEX={}", gap.thunk_index);
                        }
                        None => {
                            println!("R264_FIRST_MODULE_INDEX=NONE");
                            println!("R264_FIRST_THUNK_INDEX=NONE");
                        }
                    }
                    println!("R264_REVIEWED_APISET={}", u8::from(probe.reviewed_apiset));
                    println!(
                        "R264_HOST_PROVIDER_MAPPED={}",
                        u8::from(probe.host_provider_mapped)
                    );
                    println!(
                        "R264_PROVIDER_IS_KERNEL32={}",
                        u8::from(probe.provider_is_kernel32)
                    );
                    println!(
                        "R264_HOST_EXPORT_PRESENT={}",
                        u8::from(probe.host_export_present)
                    );
                    println!("R264_GUEST_ABI_VERIFIED=0");
                    println!("R264_GUEST_BOUND=0");
                    println!("R264_GUEST_EXECUTED=0");
                    println!("R264_BOOT_GATE=BLOCKED");
                    ExitCode::SUCCESS
                }
                Err(InspectError::Format(err)) => {
                    eprintln!("{err}");
                    ExitCode::from(2)
                }
                Err(InspectError::Io(err)) => {
                    eprintln!("read failed: {err}");
                    ExitCode::from(1)
                }
            };
        }
        #[cfg(not(all(target_os = "windows", target_arch = "x86_64")))]
        {
            eprintln!("R264_NATIVE_APISET_PROBE_UNSUPPORTED");
            return ExitCode::from(2);
        }
    }
    if args[0] == "first-hop" {
        let result = scan_first_hop_coverage(&mut file, length);
        match file.metadata() {
            Ok(metadata) if metadata.len() == length => {}
            Ok(_) => {
                eprintln!("read rejected: file size changed during inspection");
                return ExitCode::from(2);
            }
            Err(err) => {
                eprintln!("read failed: {err}");
                return ExitCode::from(1);
            }
        }
        return match result {
            Ok(coverage) => {
                println!("R253_IMPORT_MODULES={}", coverage.imports.modules);
                println!("R253_IMPORT_NAMED={}", coverage.imports.named);
                println!("R253_IMPORT_ORDINAL={}", coverage.imports.ordinal);
                println!("R253_HOST_CANDIDATES={}", coverage.host_candidates);
                println!("R253_TITLE_IMPORTS_VERIFIED=0");
                println!("R253_TITLE_EXECUTED=0");
                println!("R253_BOOT_GATE=BLOCKED");
                ExitCode::SUCCESS
            }
            Err(InspectError::Format(err)) => {
                eprintln!("{err}");
                ExitCode::from(2)
            }
            Err(InspectError::Io(err)) => {
                eprintln!("read failed: {err}");
                ExitCode::from(1)
            }
        };
    }
    if args[0] == "contracts"
        || args[0] == "first-uncovered"
        || args[0] == "coverage"
        || args[0] == "triage"
    {
        let result = audit_import_contracts(&mut file, length);
        match file.metadata() {
            Ok(metadata) if metadata.len() == length => {}
            Ok(_) => {
                eprintln!("read rejected: file size changed during inspection");
                return ExitCode::from(2);
            }
            Err(err) => {
                eprintln!("read failed: {err}");
                return ExitCode::from(1);
            }
        }
        return match result {
            Ok(audit) => {
                if args[0] == "contracts" {
                    println!("contract_modules {}", audit.symbols.modules);
                    println!("contract_named {}", audit.symbols.named);
                    println!("contract_ordinal {}", audit.symbols.ordinal);
                    println!(
                        "contract_recognized_win32_u32_void {}",
                        audit.recognized_win32_u32_void
                    );
                    println!(
                        "contract_recognized_win32_bool_handle_bool {}",
                        audit.recognized_win32_bool_handle_bool
                    );
                    println!(
                        "contract_recognized_win32_create_thread {}",
                        audit.recognized_win32_create_thread
                    );
                    println!(
                        "contract_recognized_win32_handle_void {}",
                        audit.recognized_win32_handle_void
                    );
                    println!(
                        "contract_recognized_win32_u32_handle {}",
                        audit.recognized_win32_u32_handle
                    );
                    println!("contract_unresolved_named {}", audit.unresolved_named);
                    println!("contract_unresolved_ordinal {}", audit.unresolved_ordinal);
                    match audit.first_gap {
                        Some(gap) => println!(
                            "contract_first_gap module={} thunk={} reason={}",
                            gap.module_index,
                            gap.thunk_index,
                            gap.reason.label()
                        ),
                        None => println!("contract_first_gap none"),
                    }
                    println!("contract_boot_gate BLOCKED");
                    println!("contract_title_executed 0");
                } else if args[0] == "coverage" {
                    let total = audit.symbols.named + audit.symbols.ordinal;
                    let reviewed = audit.recognized_win32_u32_void
                        + audit.recognized_win32_bool_handle_bool
                        + audit.recognized_win32_create_thread
                        + audit.recognized_win32_handle_void
                        + audit.recognized_win32_u32_handle;
                    let unresolved = audit.unresolved_named + audit.unresolved_ordinal;
                    println!("R283_MODULE_COVERAGE_COUNT={}", audit.module_coverage.len());
                    println!("R283_TOTAL_IMPORTS={total}");
                    println!("R283_TOTAL_REVIEWED={reviewed}");
                    println!("R283_TOTAL_UNRESOLVED={unresolved}");
                    let mut hottest_index = None;
                    let mut hottest_count = 0_usize;
                    for (index, module) in audit.module_coverage.iter().enumerate() {
                        let missing = module.unresolved_named + module.unresolved_ordinal;
                        println!(
                            "R283_MODULE index={} named={} ordinal={} reviewed={} unresolved={}",
                            index, module.named, module.ordinal, module.reviewed, missing
                        );
                        if missing > hottest_count {
                            hottest_count = missing;
                            hottest_index = Some(index);
                        }
                    }
                    match hottest_index {
                        Some(index) => {
                            println!("R283_HOTSPOT index={index} unresolved={hottest_count}")
                        }
                        None => println!("R283_HOTSPOT=NONE"),
                    }
                    // Coverage is only import metadata, never a guest boot grant.
                    println!("R283_GUEST_EXECUTED=0");
                    println!("R283_BOOT_GATE=BLOCKED");
                } else if args[0] == "triage" {
                    // Candidate classification is never import resolution. No
                    // game module name, symbol or API pointer is stored or printed.
                    let mut windows_modules = 0usize;
                    let mut windows_imports = 0usize;
                    let mut console_modules = 0usize;
                    let mut console_imports = 0usize;
                    let mut other_modules = 0usize;
                    let mut other_imports = 0usize;
                    let mut empty_modules = 0usize;
                    for module in &audit.module_coverage {
                        let imports = module.named + module.ordinal;
                        match module.family {
                            ImportModuleFamily::SharedWindowsCandidate => {
                                windows_modules += 1;
                                windows_imports += imports;
                            }
                            ImportModuleFamily::ConsoleHleCandidate => {
                                console_modules += 1;
                                console_imports += imports;
                            }
                            ImportModuleFamily::Other => {
                                other_modules += 1;
                                other_imports += imports;
                            }
                            ImportModuleFamily::UnclassifiedEmpty => {
                                empty_modules += 1;
                            }
                        }
                    }
                    debug_assert_eq!(
                        windows_imports + console_imports + other_imports,
                        audit.symbols.named + audit.symbols.ordinal
                    );
                    println!("R284_MODULES={}", audit.symbols.modules);
                    println!("R284_WINDOWS_CANDIDATE_MODULES={windows_modules}");
                    println!("R284_WINDOWS_CANDIDATE_IMPORTS={windows_imports}");
                    println!("R284_CONSOLE_HLE_CANDIDATE_MODULES={console_modules}");
                    println!("R284_CONSOLE_HLE_CANDIDATE_IMPORTS={console_imports}");
                    println!("R284_OTHER_MODULES={other_modules}");
                    println!("R284_OTHER_IMPORTS={other_imports}");
                    println!("R284_UNCLASSIFIED_EMPTY_MODULES={empty_modules}");
                    println!(
                        "R284_UNRESOLVED={}",
                        audit.unresolved_named + audit.unresolved_ordinal
                    );
                    println!("R284_VERIFIED_GUEST_BINDINGS=0");
                    println!("R284_TITLE_EXECUTED=0");
                    println!("R284_BOOT_GATE=BLOCKED");
                } else {
                    // Project existing team contract evidence. Do not duplicate
                    // the bounded descriptor/thunk parser or resolve guest imports.
                    let total = audit.symbols.named + audit.symbols.ordinal;
                    println!("R255_IMPORT_TOTAL={total}");
                    println!(
                        "R255_HOST_CANDIDATES={}",
                        audit.recognized_win32_u32_void
                            + audit.recognized_win32_bool_handle_bool
                            + audit.recognized_win32_create_thread
                            + audit.recognized_win32_handle_void
                            + audit.recognized_win32_u32_handle
                    );
                    println!(
                        "R255_NON_CANDIDATES={}",
                        audit.unresolved_named + audit.unresolved_ordinal
                    );
                    match audit.first_gap {
                        Some(gap) => {
                            println!("R255_FIRST_MODULE_INDEX={}", gap.module_index);
                            println!("R255_FIRST_THUNK_INDEX={}", gap.thunk_index);
                            println!(
                                "R255_FIRST_KIND={}",
                                if gap.reason == GapReason::UnsupportedOrdinal {
                                    "ordinal"
                                } else {
                                    "named"
                                }
                            );
                        }
                        None => {
                            println!("R255_FIRST_MODULE_INDEX=NONE");
                            println!("R255_FIRST_THUNK_INDEX=NONE");
                            println!("R255_FIRST_KIND=NONE");
                        }
                    }
                    println!("R255_VERIFIED_GUEST_BINDINGS=0");
                    println!("R255_TITLE_EXECUTED=0");
                    println!("R255_BOOT_GATE=BLOCKED");
                }
                ExitCode::SUCCESS
            }
            Err(InspectError::Format(err)) => {
                eprintln!("{err}");
                ExitCode::from(2)
            }
            Err(InspectError::Io(err)) => {
                eprintln!("read failed: {err}");
                ExitCode::from(1)
            }
        };
    }
    if args[0] == "symbols" {
        let result = scan_import_symbols(&mut file, length);
        match file.metadata() {
            Ok(metadata) if metadata.len() == length => {}
            Ok(_) => {
                eprintln!("read rejected: file size changed during inspection");
                return ExitCode::from(2);
            }
            Err(err) => {
                eprintln!("read failed: {err}");
                return ExitCode::from(1);
            }
        }
        return match result {
            Ok(counts) => {
                println!("symbols_modules {}", counts.modules);
                println!("symbols_named {}", counts.named);
                println!("symbols_ordinal {}", counts.ordinal);
                println!("symbols_total {}", counts.named + counts.ordinal);
                println!("symbols_executed 0");
                ExitCode::SUCCESS
            }
            Err(InspectError::Format(err)) => {
                eprintln!("{err}");
                ExitCode::from(2)
            }
            Err(InspectError::Io(err)) => {
                eprintln!("read failed: {err}");
                ExitCode::from(1)
            }
        };
    }
    if args[0] == "imports" {
        let result = scan_import_names(&mut file, length);
        match file.metadata() {
            Ok(metadata) if metadata.len() == length => {}
            Ok(_) => {
                eprintln!("read rejected: file size changed during inspection");
                return ExitCode::from(2);
            }
            Err(err) => {
                eprintln!("read failed: {err}");
                return ExitCode::from(1);
            }
        }
        return match result {
            Ok(modules) => {
                for dll in &modules {
                    println!("import_module {dll}");
                }
                println!("imports_count {}", modules.len());
                ExitCode::SUCCESS
            }
            Err(InspectError::Format(err)) => {
                eprintln!("{err}");
                ExitCode::from(2)
            }
            Err(InspectError::Io(err)) => {
                eprintln!("read failed: {err}");
                ExitCode::from(1)
            }
        };
    }
    let result = inspect_reader(&mut file, length);
    match file.metadata() {
        Ok(metadata) if metadata.len() == length => {}
        Ok(_) => {
            eprintln!("read rejected: file size changed during inspection");
            return ExitCode::from(2);
        }
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    }
    match result {
        Ok(info) => {
            println!("kind exe-machine-amd64-pe32plus");
            println!("image_base 0x{:016x}", info.image_base);
            println!("entry_rva 0x{:08x}", info.entry_rva);
            println!("image_size {}", info.image_size);
            println!("headers_size {}", info.headers_size);
            println!("sections {}", info.section_count);
            ExitCode::SUCCESS
        }
        Err(InspectError::Format(err)) => {
            eprintln!("{err}");
            ExitCode::from(2)
        }
        Err(InspectError::Io(err)) => {
            eprintln!("read failed: {err}");
            ExitCode::from(1)
        }
    }
}

#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
fn run_verified(path: &std::ffi::OsStr) -> ExitCode {
    use std::io::Read;

    let mut file = match File::open(std::path::Path::new(path)) {
        Ok(file) => file,
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    };
    let length = match file.metadata() {
        Ok(metadata) => metadata.len(),
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    };
    // No arbitrary title is permitted to reach an executable mapping.
    // Limit reads to the R233 original 1024-byte one-section acceptance fixture.
    if length != 0x400 {
        eprintln!("R247_UNSUPPORTED_TITLE_NO_EXECUTION");
        return ExitCode::from(2);
    }
    let mut bytes = [0u8; 0x400];
    if let Err(err) = file.read_exact(&mut bytes) {
        eprintln!("read failed: {err}");
        return ExitCode::from(1);
    }
    match file.metadata() {
        Ok(metadata) if metadata.len() == length => {}
        Ok(_) => {
            eprintln!("R247_INPUT_LENGTH_CHANGED_NO_EXECUTION");
            return ExitCode::from(2);
        }
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    }

    match neptune_pe::native_entry::run_verified_synthetic_pe_entry(&bytes, [20, 2, 3, 5, 7]) {
        Ok(observed)
            if observed.value == 15
                && observed.protection_before == neptune_pe::native_entry::PAGE_READWRITE
                && observed.protection_after == neptune_pe::native_entry::PAGE_EXECUTE_READ
                && observed.released =>
        {
            println!(
                "R247_REVIEWED_SYNTHETIC_NATIVE_PASS value={} before={} after={} released={}",
                observed.value,
                observed.protection_before,
                observed.protection_after,
                observed.released
            );
            ExitCode::SUCCESS
        }
        Ok(_) => {
            eprintln!("R247_NATIVE_RESULT_MISMATCH");
            ExitCode::from(2)
        }
        Err(_) => {
            eprintln!("R247_UNREVIEWED_ENTRY_NO_EXECUTION");
            ExitCode::from(2)
        }
    }
}

#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
fn run_import_verified(
    path: &std::ffi::OsStr,
    a: &std::ffi::OsStr,
    b: &std::ffi::OsStr,
    mode: VerifiedImportMode,
) -> ExitCode {
    use std::io::Read;
    let ordinal = matches!(mode, VerifiedImportMode::Ordinal);
    let dual = matches!(mode, VerifiedImportMode::Dual);
    let pid = matches!(mode, VerifiedImportMode::PidAdapter);
    let marker = |named: &'static str,
                  ordinal_name: &'static str,
                  dual_name: &'static str,
                  pid_name: &'static str| {
        if pid {
            pid_name
        } else if dual {
            dual_name
        } else if ordinal {
            ordinal_name
        } else {
            named
        }
    };

    let Some((a, b)) = a
        .to_str()
        .and_then(|n| n.parse::<u32>().ok())
        .zip(b.to_str().and_then(|n| n.parse::<u32>().ok()))
    else {
        eprintln!(
            "{}",
            marker(
                "R248_INVALID_U32_ARGUMENT",
                "R249_INVALID_U32_ARGUMENT",
                "R250_INVALID_U32_ARGUMENT",
                "R250_INVALID_U32_ARGUMENT"
            )
        );
        return ExitCode::from(2);
    };

    let mut file = match File::open(std::path::Path::new(path)) {
        Ok(file) => file,
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    };
    let length = match file.metadata() {
        Ok(metadata) => metadata.len(),
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    };
    // No title code is ever mapped. R234 accepts exactly one original 1536-byte
    // synthetic PE with an independently reviewed Win64 host callback.
    if length != 0x600 {
        eprintln!(
            "{}",
            marker(
                "R248_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION",
                "R249_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION",
                "R250_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION",
                "R250_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION"
            )
        );
        return ExitCode::from(2);
    }
    let mut source = [0u8; 0x600];
    if let Err(err) = file.read_exact(&mut source) {
        eprintln!("read failed: {err}");
        return ExitCode::from(1);
    }
    match file.metadata() {
        Ok(metadata) if metadata.len() == length => {}
        Ok(_) => {
            eprintln!(
                "{}",
                marker(
                    "R248_INPUT_LENGTH_CHANGED_NO_EXECUTION",
                    "R249_INPUT_LENGTH_CHANGED_NO_EXECUTION",
                    "R250_INPUT_LENGTH_CHANGED_NO_EXECUTION",
                    "R250_INPUT_LENGTH_CHANGED_NO_EXECUTION"
                )
            );
            return ExitCode::from(2);
        }
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    }

    let ordinal_value = (a ^ b).wrapping_add(0x1357_9bdf_u32);
    let expected = if pid {
        std::process::id()
    } else if dual {
        a.wrapping_sub(b).wrapping_add(ordinal_value)
    } else if ordinal {
        ordinal_value
    } else {
        a.wrapping_sub(b)
    };
    let result = if pid {
        neptune_pe::native_entry::run_verified_synthetic_pid_import_pe(&source, a, b)
    } else if dual {
        neptune_pe::native_entry::run_verified_synthetic_dual_import_pe(&source, a, b)
    } else if ordinal {
        neptune_pe::native_entry::run_verified_synthetic_ordinal_import_pe(&source, a, b)
    } else {
        neptune_pe::native_entry::run_verified_synthetic_import_pe(&source, a, b)
    };
    match result {
        Ok(observed)
            if observed.value == expected
                && observed.code_before == neptune_pe::native_entry::PAGE_READWRITE
                && observed.code_after == neptune_pe::native_entry::PAGE_EXECUTE_READ
                && observed.data_after == neptune_pe::native_entry::PAGE_READWRITE
                && observed.bound_iat_nonzero
                && observed.released
                && observed.unwind_registered
                && observed.unwind_removed
                && observed.virtual_unwind_prolog
                && observed.virtual_unwind_body
                && observed.virtual_unwind_epilog =>
        {
            let pass = marker(
                "R248_REVIEWED_IMPORT_NATIVE_PASS",
                "R249_REVIEWED_ORDINAL_NATIVE_PASS",
                "R250_REVIEWED_DUAL_NATIVE_PASS",
                "R250_REVIEWED_PID_NATIVE_PASS",
            );
            println!(
                "{pass} value={} code_before={} code_after={} data_after={} bound_iat={} released={} unwind_registered={} unwind_removed={} virtual_unwind_prolog={} virtual_unwind_body={} virtual_unwind_epilog={}",
                observed.value,
                observed.code_before,
                observed.code_after,
                observed.data_after,
                observed.bound_iat_nonzero,
                observed.released,
                observed.unwind_registered,
                observed.unwind_removed,
                observed.virtual_unwind_prolog,
                observed.virtual_unwind_body,
                observed.virtual_unwind_epilog
            );
            ExitCode::SUCCESS
        }
        Ok(_) => {
            eprintln!(
                "{}",
                marker(
                    "R248_IMPORT_ORACLE_OR_LIFETIME_MISMATCH",
                    "R249_ORDINAL_ORACLE_OR_LIFETIME_MISMATCH",
                    "R250_DUAL_ORACLE_OR_LIFETIME_MISMATCH",
                    "R250_PID_ORACLE_OR_LIFETIME_MISMATCH"
                )
            );
            ExitCode::from(2)
        }
        Err(_) => {
            eprintln!(
                "{}",
                marker(
                    "R248_UNREVIEWED_IMPORT_NO_EXECUTION",
                    "R249_UNREVIEWED_ORDINAL_NO_EXECUTION",
                    "R250_UNREVIEWED_DUAL_NO_EXECUTION",
                    "R250_UNREVIEWED_NAMED_PID_NO_EXECUTION"
                )
            );
            ExitCode::from(2)
        }
    }
}

#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
fn probe_host_export_cli(
    module: &std::ffi::OsStr,
    export: &std::ffi::OsStr,
    signature: &std::ffi::OsStr,
) -> ExitCode {
    let (Some(module), Some(export), Some(signature)) =
        (module.to_str(), export.to_str(), signature.to_str())
    else {
        eprintln!("R249_UNSUPPORTED_HOST_EXPORT_NO_BIND");
        return ExitCode::from(2);
    };

    match neptune_pe::host_export::probe_host_export(module, export, signature) {
        Ok(observed) if observed.module_pinned && observed.module_released => {
            println!(
                "R249_WIN32_HOST_EXPORT_PASS pid={} module_pinned={} module_released={}",
                observed.process_id, observed.module_pinned, observed.module_released
            );
            ExitCode::SUCCESS
        }
        Ok(_) => {
            eprintln!("R249_HOST_EXPORT_LIFETIME_MISMATCH");
            ExitCode::from(2)
        }
        Err(err) if err.kind() == std::io::ErrorKind::PermissionDenied => {
            eprintln!("R249_UNSUPPORTED_HOST_EXPORT_NO_BIND");
            ExitCode::from(2)
        }
        Err(_) => {
            eprintln!("R249_HOST_EXPORT_BIND_FAILED");
            ExitCode::from(2)
        }
    }
}

#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
fn run_win32_import_verified(path: &std::ffi::OsStr) -> ExitCode {
    use std::io::Read;

    let mut file = match File::open(std::path::Path::new(path)) {
        Ok(file) => file,
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    };
    let length = match file.metadata() {
        Ok(metadata) => metadata.len(),
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    };
    if length != 0x600 {
        eprintln!("R250_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION");
        return ExitCode::from(2);
    }
    let mut source = [0u8; 0x600];
    if let Err(err) = file.read_exact(&mut source) {
        eprintln!("read failed: {err}");
        return ExitCode::from(1);
    }
    match file.metadata() {
        Ok(metadata) if metadata.len() == length => {}
        Ok(_) => {
            eprintln!("R250_INPUT_LENGTH_CHANGED_NO_EXECUTION");
            return ExitCode::from(2);
        }
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    }
    match neptune_pe::host_export::run_verified_win32_import_pe(&source) {
        Ok(observed)
            if observed.code_before == neptune_pe::native_entry::PAGE_READWRITE
                && observed.code_after == neptune_pe::native_entry::PAGE_EXECUTE_READ
                && observed.data_after == neptune_pe::native_entry::PAGE_READWRITE
                && observed.bound_iat_nonzero
                && observed.released
                && observed.unwind_registered
                && observed.unwind_removed =>
        {
            println!(
                "R250_WIN32_IAT_IMPORT_PASS pid={} code_before={} code_after={} data_after={} bound_iat={} released={} unwind_registered={} unwind_removed={}",
                observed.value,
                observed.code_before,
                observed.code_after,
                observed.data_after,
                observed.bound_iat_nonzero,
                observed.released,
                observed.unwind_registered,
                observed.unwind_removed
            );
            ExitCode::SUCCESS
        }
        Ok(_) => {
            eprintln!("R250_WIN32_IAT_OWNERSHIP_MISMATCH");
            ExitCode::from(2)
        }
        Err(err) if err.kind() == std::io::ErrorKind::PermissionDenied => {
            eprintln!("R250_UNREVIEWED_IMPORT_NO_EXECUTION");
            ExitCode::from(2)
        }
        Err(_) => {
            eprintln!("R250_WIN32_IMPORT_FAILED_CLOSED");
            ExitCode::from(2)
        }
    }
}

#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
fn run_win32_two_verified(path: &std::ffi::OsStr, api_set_guest: bool) -> ExitCode {
    use std::io::Read;

    let mut file = match File::open(std::path::Path::new(path)) {
        Ok(file) => file,
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    };
    let length = match file.metadata() {
        Ok(metadata) => metadata.len(),
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    };
    if length != 0x600 {
        eprintln!(
            "{}",
            if api_set_guest {
                "R259_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION"
            } else {
                "R251_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION"
            }
        );
        return ExitCode::from(2);
    }
    let mut source = [0u8; 0x600];
    if let Err(err) = file.read_exact(&mut source) {
        eprintln!("read failed: {err}");
        return ExitCode::from(1);
    }
    match file.metadata() {
        Ok(metadata) if metadata.len() == length => {}
        Ok(_) => {
            eprintln!(
                "{}",
                if api_set_guest {
                    "R259_INPUT_LENGTH_CHANGED_NO_EXECUTION"
                } else {
                    "R251_INPUT_LENGTH_CHANGED_NO_EXECUTION"
                }
            );
            return ExitCode::from(2);
        }
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    }
    let result = if api_set_guest {
        neptune_pe::host_export::run_verified_two_apiset_win32_import_pe(&source)
    } else {
        neptune_pe::host_export::run_verified_two_win32_import_pe(&source)
    };
    match result {
        Ok(obs)
            if obs.call.bound_slots == 2
                && obs.call.code_before == neptune_pe::native_entry::PAGE_READWRITE
                && obs.call.code_after == neptune_pe::native_entry::PAGE_EXECUTE_READ
                && obs.call.data_after == neptune_pe::native_entry::PAGE_READWRITE
                && obs.call.bound_iat_nonzero
                && obs.call.released
                && obs.call.unwind_registered
                && obs.call.unwind_removed =>
        {
            println!(
                "{} pid={} tid={} sum={} bound_slots={}",
                if api_set_guest {
                    "R259_APISET_WIN32_TWO_IMPORT_PASS"
                } else {
                    "R251_WIN32_TWO_IMPORT_PASS"
                },
                obs.process_id,
                obs.thread_id,
                obs.call.value,
                obs.call.bound_slots
            );
            ExitCode::SUCCESS
        }
        Ok(_) => {
            eprintln!(
                "{}",
                if api_set_guest {
                    "R259_TWO_IMPORT_STATE_MISMATCH"
                } else {
                    "R251_TWO_IMPORT_STATE_MISMATCH"
                }
            );
            ExitCode::from(2)
        }
        Err(err) if err.kind() == std::io::ErrorKind::PermissionDenied => {
            eprintln!(
                "{}",
                if api_set_guest {
                    "R259_UNREVIEWED_APISET_IMPORT_NO_EXECUTION"
                } else {
                    "R251_UNREVIEWED_IMPORT_NO_EXECUTION"
                }
            );
            ExitCode::from(2)
        }
        Err(_) => {
            eprintln!(
                "{}",
                if api_set_guest {
                    "R259_TWO_IMPORT_FAILED_CLOSED"
                } else {
                    "R251_TWO_IMPORT_FAILED_CLOSED"
                }
            );
            ExitCode::from(2)
        }
    }
}
