//! Native read-only Hyprland IPC, input event batches and canvas motion.
mod motion;
//! The caller retains the Python and hyprctl fallback paths.
use std::ffi::CStr;
use std::io::{self, Read, Write};
use std::os::raw::c_char;
use std::os::unix::ffi::OsStrExt;
use std::os::unix::net::UnixStream;
use std::path::Path;
use std::time::Duration;

const MAX_RESPONSE: usize = 4 * 1024 * 1024;

fn allowed(command: &str) -> bool {
    matches!(command, "monitors" | "clients" | "activewindow" | "activeworkspace" | "cursorpos")
}

pub fn query(path: &Path, command: &str, out: &mut [u8]) -> io::Result<usize> {
    if !allowed(command) {
        return Err(io::Error::new(io::ErrorKind::InvalidInput, "unsupported query"));
    }
    let mut stream = UnixStream::connect(path)?;
    stream.set_read_timeout(Some(Duration::from_millis(100)))?;
    stream.set_write_timeout(Some(Duration::from_millis(100)))?;
    stream.write_all(format!("j/{command}").as_bytes())?;
    let cap = out.len().min(MAX_RESPONSE);
    let mut total = 0;
    loop {
        if total == cap {
            let mut extra = [0u8; 1];
            return if stream.read(&mut extra)? == 0 {
                Ok(total)
            } else {
                Err(io::Error::new(io::ErrorKind::InvalidData, "response exceeds capacity"))
            };
        }
        let read = stream.read(&mut out[total..cap])?;
        if read == 0 { return Ok(total); }
        total += read;
    }
}

/// # Safety
/// path and command must be valid NUL-terminated C strings; output must point
/// to cap writable bytes and must not alias either input. Caller owns output.
#[no_mangle]
pub unsafe extern "C" fn pi_hypr_query(
    path: *const c_char,
    command: *const c_char,
    output: *mut u8,
    cap: usize,
) -> isize {
    if path.is_null() || command.is_null() || output.is_null() || cap == 0 || cap > MAX_RESPONSE {
        return -1;
    }
    let path = Path::new(std::ffi::OsStr::from_bytes(CStr::from_ptr(path).to_bytes()));
    let command = match CStr::from_ptr(command).to_str() {
        Ok(s) => s,
        Err(_) => return -1,
    };
    let out = std::slice::from_raw_parts_mut(output, cap);
    query(path, command, out).map(|n| n as isize).unwrap_or(-1)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::os::unix::net::UnixListener;
    use std::thread;
    use std::time::{SystemTime, UNIX_EPOCH};
    fn exercise(response: &'static [u8], size: usize) -> io::Result<Vec<u8>> {
        let temp = std::env::temp_dir().join(format!(
            "pi-core-test-{}-{}", std::process::id(),
            SystemTime::now().duration_since(UNIX_EPOCH).unwrap().as_nanos()
        ));
        let listener = UnixListener::bind(&temp)?;
        let worker = thread::spawn(move || {
            let (mut peer, _) = listener.accept().unwrap();
            let mut request = [0; 9];
            peer.read_exact(&mut request).unwrap();
            assert_eq!(&request, b"j/clients");
            peer.write_all(response).unwrap();
        });
        let mut data = vec![0; size];
        let result = query(&temp, "clients", &mut data);
        worker.join().unwrap();
        std::fs::remove_file(temp)?;
        result.map(|n| { data.truncate(n); data })
    }
    #[test]
    fn reads_response() { assert_eq!(exercise(b"[]", 32).unwrap(), b"[]"); }
    #[test]
    fn capacity_checked() { assert!(exercise(b"[12345]", 2).is_err()); }
    #[test]
    fn rejects_mutation() {
        assert_eq!(query(Path::new("/not-used"), "dispatch", &mut [0; 1]).unwrap_err().kind(), io::ErrorKind::InvalidInput);
    }
}
