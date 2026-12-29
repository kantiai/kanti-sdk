#![no_std]
//! Raw ABI for the serialized C voice. Use kanti-tts-embedded for a safe sink.
use core::ffi::{c_char, c_int, c_void};

pub const SAMPLE_RATE: u32 = 24000;
pub const DEFAULT_SEED: u32 = 0x5EED1234;
pub type Sink = unsafe extern "C" fn(*const i16, usize, *mut c_void) -> c_int;

#[repr(C)]
pub struct Output {
    pub status: c_int,
    pub count: usize,
}

extern "C" {
    /// The text must be NUL terminated. The callback must not unwind.
    pub fn kanti_stream(text: *const c_char, seed: u32, sink: Sink, user: *mut c_void) -> Output;
    /// Provide a writable, non-overlapping buffer of capacity samples.
    pub fn kanti_say(text: *const c_char, seed: u32, pcm: *mut i16, capacity: usize) -> Output;
}
