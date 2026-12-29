use kanti_tts_embedded::{Voice, Error};
use std::ffi::CString;
use std::sync::Mutex;

// Both integration tests own the same native voice.
static VOICE: Mutex<()> = Mutex::new(());

#[test]
fn corpus() {
    let _owner = VOICE.lock().unwrap();
    let voice = Voice::default();
    let mut pcm = vec![0; 300000];
    assert_eq!(voice.say(c"", &mut pcm), Err(Error::Empty));
    assert_eq!(voice.stream(c"Hello.", |_| Err(42)), Err(Error::Sink(42)));
    let mut lines = 0;
    for (text,row) in include_str!("../../../test/sentences.txt").lines()
        .zip(include_str!("../../../test/expected.txt").lines()) {
        let text = CString::new(text).unwrap();
        let values: Vec<u32> = row.split_whitespace().map(|s| s.parse().unwrap()).collect();
        let mut hash = 2166136261u32;
        let count = voice.stream(&text, |block| {
            for s in block {
                for b in s.to_le_bytes() { hash = (hash ^ b as u32).wrapping_mul(16777619); }
            }
            Ok::<(), ()>(())
        }).unwrap();
        lines += 1;
        assert_eq!(values,[lines,count as u32,hash]);
    }
    assert_eq!(lines,50);
    assert_eq!(voice.say(c"Hello, I am Kanti.", &mut pcm).unwrap().len(),39552);
}

struct Player {
    pcm: Vec<i16>,
    rate: u32,
}

impl kanti_tts_embedded::Sink for Player {
    type Error = ();
    fn write(&mut self, block: &[i16]) -> Result<(), ()> {
        self.pcm.extend_from_slice(block);
        Ok(())
    }
    fn play(&mut self, rate: u32) -> Result<(), ()> {
        self.rate = rate;
        Ok(())
    }
}

#[test]
fn playback() {
    let _owner = VOICE.lock().unwrap();
    let voice = Voice { seed: 42 };
    let mut player = Player { pcm: Vec::new(), rate: 0 };
    let count = voice.speak(c"Hello.", &mut player).unwrap();
    assert_eq!(player.rate, 24000);
    assert_eq!(player.pcm.len(), count);
    let mut buf = vec![0; count];
    assert_eq!(voice.say(c"Hello.", &mut buf).unwrap(), player.pcm);
    assert_eq!(voice.say(c"Hello.", &mut buf[..1]), Err(Error::NoSpace));
}
