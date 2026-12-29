#![no_std]
//! Kanti Tiny. Use one worker and consume each borrowed block before returning.
use core::{ffi::{c_int, c_void, CStr}, slice};
use kanti_tts_embedded_sys as sys;
pub use sys::{SAMPLE_RATE, DEFAULT_SEED};

#[derive(Debug, PartialEq, Eq)]
pub enum Error<E = core::convert::Infallible> {
    Empty, Busy, NoSpace, NoSpeech, Invalid, Sink(E),
}

pub trait Sink {
    type Error;
    fn write(&mut self, samples: &[i16]) -> Result<(), Self::Error>;
    fn play(&mut self, rate: u32) -> Result<(), Self::Error>;
}

#[derive(Clone, Copy)]
pub struct Voice { pub seed: u32 }

impl Default for Voice {
    fn default() -> Self { Self { seed: DEFAULT_SEED } }
}

fn check<E>(out: sys::Output) -> Result<usize, Error<E>> {
    match out.status {
        0 => Ok(out.count),
        1 => Err(Error::Empty),
        2 => Err(Error::Busy),
        3 => Err(Error::NoSpace),
        6 => Err(Error::NoSpeech),
        _ => Err(Error::Invalid),
    }
}

struct Callback<F, E>(F, Option<E>);
unsafe extern "C" fn forward<F, E>(p: *const i16, n: usize, user: *mut c_void) -> c_int
where F: FnMut(&[i16]) -> Result<(), E> {
    // kanti_stream is synchronous and p holds n samples for this call.
    let cb = &mut *user.cast::<Callback<F, E>>();
    match (cb.0)(slice::from_raw_parts(p, n)) {
        Ok(()) => 0,
        Err(e) => { cb.1 = Some(e); 1 }
    }
}

impl Voice {
    pub fn say<'a>(&self, text: &CStr, pcm: &'a mut [i16]) -> Result<&'a [i16], Error> {
        let out = unsafe { sys::kanti_say(text.as_ptr(), self.seed, pcm.as_mut_ptr(), pcm.len()) };
        Ok(&pcm[..check(out)?])
    }

    /// A callback must return errors, never panic across the C boundary.
    pub fn stream<F, E>(&self, text: &CStr, write: F) -> Result<usize, Error<E>>
    where F: FnMut(&[i16]) -> Result<(), E> {
        let mut cb = Callback(write, None);
        let out = unsafe {
            sys::kanti_stream(text.as_ptr(), self.seed, forward::<F, E>,
                              (&mut cb as *mut Callback<F, E>).cast())
        };
        if let Some(e) = cb.1 { return Err(Error::Sink(e)); }
        check(out)
    }

    pub fn speak<S: Sink>(&self, text: &CStr, sink: &mut S) -> Result<usize, Error<S::Error>> {
        let n = self.stream(text, |pcm| sink.write(pcm))?;
        sink.play(SAMPLE_RATE).map_err(Error::Sink)?;
        Ok(n)
    }
}
