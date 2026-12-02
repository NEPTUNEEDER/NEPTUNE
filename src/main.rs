use std::{env, fs::File, process::ExitCode};

use neptune_pe::{
    import_scan::{scan_import_names, scan_import_symbols},
    reader::{InspectError, inspect_reader},
};

fn usage() {
    println!(
        "neptune-pe 0.1.0\nusage: neptune-pe inspect <path>\n       neptune-pe imports <path>\n       neptune-pe symbols <path>\n       neptune-pe --version\n       neptune-pe --help"
    );
}

fn main() -> ExitCode {
    let args: Vec<_> = env::args_os().skip(1).collect();
    if args.len() == 1 && args[0] == "--version" {
        println!("neptune-pe 0.1.0");
        return ExitCode::SUCCESS;
    }
    if args.len() == 1 && args[0] == "--help" {
        usage();
        return ExitCode::SUCCESS;
    }
    if args.len() != 2 || (args[0] != "inspect" && args[0] != "imports" && args[0] != "symbols") {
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
