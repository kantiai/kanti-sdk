//! A small English voice for Tauri apps. It speaks from Rust or from JavaScript, offline,
//! without a click, and sounds the same on Mac, Windows and Linux.
//!
//! Add it to your `tauri::Builder`:
//!
//! ```no_run
//! use tauri_plugin_kanti_tts::KantiExt;
//!
//! # fn app<R: tauri::Runtime>(builder: tauri::Builder<R>) {
//! builder
//!     .plugin(tauri_plugin_kanti_tts::init())
//!     .setup(|app| {
//!         app.kanti().speak("Your app is ready.");
//!         Ok(())
//!     });
//! # }
//! ```

use std::num::NonZero;
use std::sync::atomic::{AtomicU32, AtomicU64, Ordering::SeqCst};
use std::sync::mpsc::{channel, Receiver, Sender};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use tauri::async_runtime::{spawn_blocking, JoinHandle};
use tauri::plugin::{Builder, TauriPlugin};
use tauri::{ipc::Response, Manager, Runtime, State};

/// Samples per second of the voice.
pub const SAMPLE_RATE: u32 = 24_000;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Error {
    /// The text is empty or has no English words.
    Text(String),
    /// The computer has no sound output, or it refused.
    Audio(String),
}

impl std::fmt::Display for Error {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Error::Text(message) | Error::Audio(message) => f.write_str(message),
        }
    }
}
impl std::error::Error for Error {}
impl serde::Serialize for Error {
    fn serialize<S: serde::Serializer>(&self, serializer: S) -> Result<S::Ok, S::Error> {
        serializer.serialize_str(&self.to_string())
    }
}

/// `true` when the line was heard to its end, `false` when it was stopped.
pub type Heard = Result<bool, Error>;

struct Line {
    samples: Vec<f32>,
    ticket: u64,
    heard: Sender<Heard>,
}

struct Shared {
    /// Each `speak` and each `stop` takes the next number. A line plays while its number is the newest.
    newest: AtomicU64,
    /// The volume, as the bits of an f32.
    volume: AtomicU32,
}

impl Shared {
    fn wanted(&self, ticket: u64) -> bool {
        self.newest.load(SeqCst) == ticket
    }
    fn volume(&self) -> f32 {
        f32::from_bits(self.volume.load(SeqCst))
    }
}

/// The voice of the app. Get it with `app.kanti()`.
pub struct Kanti {
    shared: Arc<Shared>,
    lines: Mutex<Sender<Line>>,
}

impl Kanti {
    fn new() -> Self {
        let shared = Arc::new(Shared {
            newest: AtomicU64::new(0),
            volume: AtomicU32::new(1f32.to_bits()),
        });
        let (lines, queue) = channel();
        let speaker = shared.clone();
        // A sound device stays on the thread that opened it.
        std::thread::spawn(move || play_lines(queue, &speaker));
        Kanti {
            shared,
            lines: Mutex::new(lines),
        }
    }

    /// Speak a text. A line that is still playing stops first. You do not have to await the result.
    pub fn speak(&self, text: impl Into<String>) -> JoinHandle<Heard> {
        self.speak_with_seed(text, None)
    }

    /// The same text and seed always give the same samples.
    pub fn speak_with_seed(&self, text: impl Into<String>, seed: Option<u32>) -> JoinHandle<Heard> {
        let ticket = self.shared.newest.fetch_add(1, SeqCst) + 1;
        let shared = self.shared.clone();
        let lines = self.lines.lock().unwrap_or_else(|e| e.into_inner()).clone();
        let text = text.into();
        spawn_blocking(move || {
            let mut samples = Vec::new();
            let made = kanti_tts::stream(&text, seed, |part| {
                samples.extend(part.iter().map(|s| *s as f32 / 32768.0));
                shared.wanted(ticket)
            });
            match made {
                Err(kanti_tts::Error::Aborted) => return Ok(false),
                Err(error) => return Err(Error::Text(error.to_string())),
                Ok(_) => {}
            }
            let ended = || Error::Audio("The sound thread ended.".into());
            let (heard, answer) = channel();
            let line = Line { samples, ticket, heard };
            lines.send(line).map_err(|_| ended())?;
            answer.recv().map_err(|_| ended())?
        })
    }

    /// Stop at once.
    pub fn stop(&self) {
        self.shared.newest.fetch_add(1, SeqCst);
    }

    /// 0 is silent, 1 is normal. It also changes the line that is playing.
    pub fn set_volume(&self, volume: f32) {
        self.shared.volume.store(volume.max(0.0).to_bits(), SeqCst);
    }

    /// The bytes of a WAV file, 24 kHz mono, without playing it.
    pub fn wav(&self, text: &str, seed: Option<u32>) -> Result<Vec<u8>, Error> {
        match seed {
            Some(seed) => kanti_tts::wav_with_seed(text, seed),
            None => kanti_tts::wav(text),
        }
        .map_err(|error| Error::Text(error.to_string()))
    }
}

fn play_lines(queue: Receiver<Line>, shared: &Shared) {
    let mut device = None;
    for line in queue {
        let heard = if shared.wanted(line.ticket) {
            play(&mut device, line.samples, line.ticket, shared)
        } else {
            Ok(false)
        };
        if heard.is_err() {
            // Open the device again next time, for example after somebody pulled out the headphones.
            device = None;
        }
        // It is fine when nobody waits for the answer.
        let _ = line.heard.send(heard);
    }
}

fn play(device: &mut Option<rodio::MixerDeviceSink>, samples: Vec<f32>, ticket: u64, shared: &Shared) -> Heard {
    if device.is_none() {
        let mut opened = rodio::DeviceSinkBuilder::open_default_sink().map_err(|e| Error::Audio(e.to_string()))?;
        opened.log_on_drop(false);
        *device = Some(opened);
    }
    let player = rodio::Player::connect_new(device.as_ref().expect("opened above").mixer());
    player.set_volume(shared.volume());
    let length = Duration::from_secs_f64(samples.len() as f64 / SAMPLE_RATE as f64);
    let (mono, rate) = (NonZero::new(1).unwrap(), NonZero::new(SAMPLE_RATE).unwrap());
    player.append(rodio::buffer::SamplesBuffer::new(mono, rate, samples));
    let start = Instant::now();
    while !player.empty() {
        if !shared.wanted(ticket) {
            player.stop();
            return Ok(false);
        }
        if start.elapsed() > length + Duration::from_secs(5) {
            return Err(Error::Audio("The sound output does not take any sound.".into()));
        }
        player.set_volume(shared.volume());
        std::thread::sleep(Duration::from_millis(10));
    }
    Ok(true)
}

/// Gives the app, a window or a handle its voice.
pub trait KantiExt<R: Runtime> {
    fn kanti(&self) -> State<'_, Kanti>;
}
impl<R: Runtime, T: Manager<R>> KantiExt<R> for T {
    fn kanti(&self) -> State<'_, Kanti> {
        self.state::<Kanti>()
    }
}

#[tauri::command]
async fn speak(kanti: State<'_, Kanti>, text: String, seed: Option<u32>) -> Result<bool, Error> {
    let line = kanti.speak_with_seed(text, seed);
    line.await.map_err(|e| Error::Audio(e.to_string()))?
}

#[tauri::command]
fn stop(kanti: State<'_, Kanti>) {
    kanti.stop()
}

#[tauri::command]
fn set_volume(kanti: State<'_, Kanti>, volume: f32) {
    kanti.set_volume(volume)
}

#[tauri::command]
async fn wav(kanti: State<'_, Kanti>, text: String, seed: Option<u32>) -> Result<Response, Error> {
    kanti.wav(&text, seed).map(Response::new)
}

/// Add it with `.plugin(tauri_plugin_kanti_tts::init())`.
pub fn init<R: Runtime>() -> TauriPlugin<R> {
    Builder::new("kanti-tts")
        .invoke_handler(tauri::generate_handler![speak, stop, set_volume, wav])
        .setup(|app, _| {
            app.manage(Kanti::new());
            Ok(())
        })
        .build()
}
