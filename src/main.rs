use std::{
    env,
    fs::File,
    io::{self, Read},
    process::ExitCode,
};

const MAX_INPUT_BYTES: u64 = 64 * 1024 * 1024;

fn read_bounded<R: Read>(reader: R, limit: u64) -> io::Result<Option<Vec<u8>>> {
    let read_limit = limit
        .checked_add(1)
        .ok_or_else(|| io::Error::new(io::ErrorKind::InvalidInput, "invalid input limit"))?;
    let mut input = Vec::new();
    reader.take(read_limit).read_to_end(&mut input)?;
    Ok((input.len() as u64 <= limit).then_some(input))
}

fn usage() {
    println!(
        "neptune-pe 0.1.0\nusage: neptune-pe inspect <path>\n       neptune-pe --version\n       neptune-pe --help"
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
    if args.len() != 2 || args[0] != "inspect" {
        usage();
        return ExitCode::from(2);
    }
    let file = match File::open(&args[1]) {
        Ok(file) => file,
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    };
    let input = match read_bounded(file, MAX_INPUT_BYTES) {
        Ok(Some(bytes)) => bytes,
        Ok(None) => {
            eprintln!("read rejected: input exceeds {MAX_INPUT_BYTES} byte limit");
            return ExitCode::from(2);
        }
        Err(err) => {
            eprintln!("read failed: {err}");
            return ExitCode::from(1);
        }
    };
    match neptune_pe::inspect(&input) {
        Ok(info) => {
            println!("kind exe-machine-amd64-pe32plus");
            println!("image_base 0x{:016x}", info.image_base);
            println!("entry_rva 0x{:08x}", info.entry_rva);
            println!("image_size {}", info.image_size);
            println!("headers_size {}", info.headers_size);
            println!("sections {}", info.section_count);
            ExitCode::SUCCESS
        }
        Err(err) => {
            eprintln!("{err}");
            ExitCode::from(2)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::read_bounded;
    use std::io::{self, Cursor, Read};

    #[test]
    fn cap_rejects_one_extra_byte_without_consuming_full_stream() {
        let original = Cursor::new(b"abcdef".to_vec());
        assert!(read_bounded(original, 4).unwrap().is_none());
        assert_eq!(
            read_bounded(Cursor::new(b"abcd"), 4).unwrap(),
            Some(b"abcd".to_vec())
        );
        assert_eq!(read_bounded(Cursor::new(b""), 0).unwrap(), Some(Vec::new()));
    }

    #[test]
    fn errors_are_not_converted_to_empty_files() {
        struct FailingReader;
        impl Read for FailingReader {
            fn read(&mut self, _: &mut [u8]) -> io::Result<usize> {
                Err(io::Error::other("injected read failure"))
            }
        }
        assert!(read_bounded(FailingReader, 4).is_err());
        assert!(read_bounded(Cursor::new(b"ok"), u64::MAX).is_err());
    }
}
