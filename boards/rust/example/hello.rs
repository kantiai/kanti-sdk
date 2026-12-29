#![no_std]
use kanti_tts_embedded::{Sink, Voice, Error};

pub fn hello<S: Sink>(speaker: &mut S) -> Result<usize, Error<S::Error>> {
    Voice::default().speak(c"Hello, I am Kanti.", speaker)
}
