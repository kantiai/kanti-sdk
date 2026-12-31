//! Speaks the 50 reference sentences on an emulated Cortex-M7 and compares every sample.
#![no_std]
#![no_main]

use cortex_m_rt::entry;
use cortex_m_semihosting::{debug, hprintln};
use kanti_tts_embedded::{Error, Voice};
use panic_semihosting as _;

include!(concat!(env!("OUT_DIR"), "/rows.rs"));

#[entry]
fn main() -> ! {
    let voice = Voice::default();
    let mut matching = 0;
    for (text, samples, want) in ROWS {
        let mut hash = 2166136261u32;
        let count = voice.stream(text, |pcm| {
            for byte in pcm.iter().flat_map(|s| s.to_le_bytes()) {
                hash = (hash ^ byte as u32).wrapping_mul(16777619);
            }
            Ok::<(), ()>(())
        });
        matching += (count == Ok(*samples) && hash == *want) as usize;
    }
    assert_eq!(voice.say(c" ", &mut [0; 8]), Err(Error::Empty));
    assert_eq!(voice.say(c"Hello.", &mut [0; 8]), Err(Error::NoSpace));
    hprintln!("{} of {} sentences match, sample for sample", matching, ROWS.len());
    debug::exit(if matching == ROWS.len() { debug::EXIT_SUCCESS } else { debug::EXIT_FAILURE });
    loop {}
}
