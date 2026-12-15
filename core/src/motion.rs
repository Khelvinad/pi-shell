//! Narrow native hot paths; Python retains device discovery and compositor policy.
use std::io::Read;
use std::os::fd::FromRawFd;

#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct InputEvent {
    pub kind: u16,
    pub code: u16,
    pub value: i32,
}

const EVENT_BYTES: usize = 24;
const MAX_BATCH: usize = 64;

fn decode(raw: &[u8]) -> Option<InputEvent> {
    if raw.len() != EVENT_BYTES { return None; }
    Some(InputEvent {
        kind: u16::from_ne_bytes(raw[16..18].try_into().ok()?),
        code: u16::from_ne_bytes(raw[18..20].try_into().ok()?),
        value: i32::from_ne_bytes(raw[20..24].try_into().ok()?),
    })
}

/// Read one kernel event batch from an already-open input descriptor.
/// The caller retains ownership of fd. The 64-bit Linux input_event ABI
/// is explicitly required; unsupported architectures return -2 before reading.
/// # Safety
/// out must point to cap writable InputEvent records, with no concurrent access.
#[no_mangle]
pub unsafe extern "C" fn pi_input_batch(fd: i32, out: *mut InputEvent, cap: usize) -> isize {
    if fd < 0 || out.is_null() || cap == 0 || cap > MAX_BATCH { return -1; }
    if !cfg!(all(target_os = "linux", target_pointer_width = "64")) { return -2; }
    let file = std::mem::ManuallyDrop::new(std::fs::File::from_raw_fd(fd));
    let mut reader = &*file;
    let mut raw = [0u8; EVENT_BYTES * MAX_BATCH];
    let size = loop {
        match reader.read(&mut raw[..EVENT_BYTES * cap]) {
            Ok(n) => break n,
            Err(e) if e.kind() == std::io::ErrorKind::Interrupted => continue,
            Err(_) => return -1,
        }
    };
    if size % EVENT_BYTES != 0 { return -1; }
    let events = std::slice::from_raw_parts_mut(out, cap);
    for (i, chunk) in raw[..size].chunks_exact(EVENT_BYTES).enumerate() {
        if let Some(e) = decode(chunk) { events[i] = e; }
        else { return -1; }
    }
    (size / EVENT_BYTES) as isize
}

pub fn glide_step(vx: f64, vy: f64, friction: f64, dt: f64) -> Option<[f64; 4]> {
    if ![vx, vy, friction, dt].iter().all(|v| v.is_finite()) || friction <= 0.0 || dt < 0.0 {
        return None;
    }
    let f = (-friction * dt).exp();
    let out = [vx * (1.0 - f) / friction, vy * (1.0 - f) / friction, vx * f, vy * f];
    if out.iter().all(|v| v.is_finite()) { Some(out) } else { None }
}

/// # Safety
/// out points to four writable doubles.
#[no_mangle]
pub unsafe extern "C" fn pi_glide_step(vx: f64, vy: f64, friction: f64, dt: f64, out: *mut f64) -> i32 {
    if out.is_null() { return -1; }
    match glide_step(vx, vy, friction, dt) {
        Some(values) => {
            std::slice::from_raw_parts_mut(out, 4).copy_from_slice(&values);
            0
        }
        None => -1,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn input_event_fields_and_signed_value() {
        let mut raw = [0u8; EVENT_BYTES];
        raw[16..18].copy_from_slice(&2u16.to_ne_bytes());
        raw[18..20].copy_from_slice(&1u16.to_ne_bytes());
        raw[20..24].copy_from_slice(&(-17i32).to_ne_bytes());
        assert_eq!(decode(&raw), Some(InputEvent {kind: 2, code: 1, value: -17}));
        assert!(decode(&raw[..23]).is_none());
    }
    #[test]
    fn glide_exact_decay() {
        let out = glide_step(1200.0, -800.0, 4.0, 0.02).unwrap();
        assert!((out[0] - (1200.0 - out[2]) / 4.0).abs() < 1e-10);
        assert!((out[1] - (-800.0 - out[3]) / 4.0).abs() < 1e-10);
        assert!(glide_step(0.0, 0.0, 0.0, 0.02).is_none());
    }
}
