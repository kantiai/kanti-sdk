//! Text to speech for Bevy. Spawn [`Say`] on an entity and it talks.
//!
//! The voice is made on the player's computer, on a worker thread. It plays through Bevy's own
//! audio, so [`PlaybackSettings`] and spatial sound work as usual. While the line plays,
//! [`Loudness`] on the same entity follows it from 0 to 1.
//!
//! ```no_run
//! use bevy::prelude::*;
//! use bevy_kanti_tts::prelude::*;
//!
//! fn main() {
//!     App::new()
//!         .add_plugins((DefaultPlugins, KantiPlugin))
//!         .add_systems(Startup, |mut commands: Commands| {
//!             commands.spawn(Say::new("The ferry leaves at six."));
//!         })
//!         .run();
//! }
//! ```

use bevy::audio::{AudioSinkPlayback, SpatialAudioSink};
use bevy::prelude::*;
use std::sync::mpsc::{Sender, channel};
use std::sync::{Arc, OnceLock, Weak};
use std::time::Duration;

pub use kanti_tts::{DEFAULT_SEED, Error, SAMPLE_RATE};

/// Everything a game needs.
pub mod prelude {
    pub use crate::{KantiPlugin, Loudness, Say, SayFailed, Spoken};
}

/// Loudness is measured over 20 milliseconds.
const WINDOW: usize = SAMPLE_RATE as usize / 50;

/// A line for this entity to say.
///
/// Insert a new one to replace the line that is playing. Remove it to stop.
#[derive(Component, Reflect, Clone, Debug, PartialEq, Eq)]
#[reflect(Component)]
#[require(Loudness)]
pub struct Say {
    /// English text. Numbers and common abbreviations are read out.
    pub text: String,
    /// The same text and seed always make the same sound.
    pub seed: u32,
}

impl Say {
    pub fn new(text: impl Into<String>) -> Self {
        Self { text: text.into(), seed: DEFAULT_SEED }
    }

    /// Another seed gives the same voice a slightly different reading.
    pub fn with_seed(mut self, seed: u32) -> Self {
        self.seed = seed;
        self
    }
}

/// How loud this entity's line is right now, from 0 to 1. Put it on a jaw or a mouth.
#[derive(Component, Reflect, Clone, Copy, Debug, Default, PartialEq)]
#[reflect(Component)]
pub struct Loudness(pub f32);

/// The line on this entity has ended.
#[derive(EntityEvent, Clone, Debug)]
pub struct Spoken {
    pub entity: Entity,
}

/// This entity's line could not be spoken, for example because it is blank.
#[derive(EntityEvent, Clone, Debug)]
pub struct SayFailed {
    pub entity: Entity,
    pub error: Error,
}

/// Adds the voice. Bevy's `AudioPlugin`, part of `DefaultPlugins`, plays it.
#[derive(Default)]
pub struct KantiPlugin;

impl Plugin for KantiPlugin {
    fn build(&self, app: &mut App) {
        app.register_type::<(Say, Loudness)>()
            .insert_resource(Worker::start())
            .add_systems(Update, (stop, ask, play, follow).chain());
    }
}

struct Clip {
    wav: Arc<[u8]>,
    levels: Vec<f32>,
    length: f32,
}
type Answer = OnceLock<Result<Clip, Error>>;

/// The engine makes one line at a time, so one thread is enough.
#[derive(Resource)]
struct Worker(Sender<(Say, Weak<Answer>)>);

impl Worker {
    fn start() -> Self {
        let (tx, rx) = channel::<(Say, Weak<Answer>)>();
        std::thread::Builder::new()
            .name("kanti-tts".into())
            .spawn(move || {
                for (line, answer) in rx {
                    // Nobody waits for a line that was replaced or whose entity is gone.
                    let Some(answer) = answer.upgrade() else { continue };
                    let _ = answer.set(clip(&line));
                }
            })
            .expect("start the kanti-tts thread");
        Self(tx)
    }
}

fn clip(line: &Say) -> Result<Clip, Error> {
    let wav = kanti_tts::wav_with_seed(&line.text, line.seed)?;
    let pcm = &wav[44..];
    let levels = pcm
        .chunks(WINDOW * 2)
        .map(|window| {
            let sum: f32 = window
                .chunks_exact(2)
                .map(|b| (i16::from_le_bytes([b[0], b[1]]) as f32 / 32768.).powi(2))
                .sum();
            (6. * (sum * 2. / window.len() as f32).sqrt()).min(1.)
        })
        .collect();
    Ok(Clip { levels, length: pcm.len() as f32 / 2. / SAMPLE_RATE as f32, wav: wav.into() })
}

#[derive(Component)]
struct Waiting(Arc<Answer>);

#[derive(Component)]
struct Speaking {
    answer: Arc<Answer>,
    time: f32,
}

type Sound = (AudioPlayer, AudioSink, SpatialAudioSink, Waiting, Speaking);

fn stop(mut gone: RemovedComponents<Say>, silent: Query<(), Without<Say>>, mut commands: Commands) {
    for entity in gone.read().filter(|e| silent.contains(*e)) {
        commands.entity(entity).remove::<Sound>().insert(Loudness(0.));
    }
}

fn ask(lines: Query<(Entity, &Say), Changed<Say>>, worker: Res<Worker>, mut commands: Commands) {
    for (entity, line) in &lines {
        let answer = Arc::new(Answer::new());
        worker.0.send((line.clone(), Arc::downgrade(&answer))).expect("the kanti-tts thread runs");
        commands.entity(entity).remove::<Sound>().insert((Waiting(answer), Loudness(0.)));
    }
}

fn play(
    waiting: Query<(Entity, &Waiting)>,
    mut sounds: ResMut<Assets<AudioSource>>,
    mut commands: Commands,
) {
    for (entity, Waiting(answer)) in &waiting {
        match answer.get() {
            None => {}
            Some(Ok(clip)) => {
                let sound = sounds.add(AudioSource { bytes: clip.wav.clone() });
                let speaking = Speaking { answer: answer.clone(), time: 0. };
                commands.entity(entity).remove::<Waiting>().insert((AudioPlayer::new(sound), speaking));
            }
            Some(Err(error)) => {
                commands.entity(entity).remove::<Waiting>();
                commands.trigger(SayFailed { entity, error: error.clone() });
            }
        }
    }
}

fn follow(
    mut speaking: Query<(
        Entity,
        &mut Speaking,
        &mut Loudness,
        Option<&AudioSink>,
        Option<&SpatialAudioSink>,
    )>,
    time: Res<Time>,
    mut commands: Commands,
) {
    for (entity, mut line, mut loudness, flat, spatial) in &mut speaking {
        let Some(Ok(clip)) = line.answer.get() else { continue };
        let length = clip.length;
        // A computer without a sound card has no sink. The line then runs on game time.
        let sink: Option<(Duration, bool)> = flat
            .map(|s| (s.position().mul_f32(s.speed()), s.empty()))
            .or_else(|| spatial.map(|s| (s.position().mul_f32(s.speed()), s.empty())));
        let (now, ended) = match sink {
            Some((position, empty)) => (position.as_secs_f32(), empty),
            None => (line.time + time.delta_secs(), line.time >= length),
        };
        let window = (now * SAMPLE_RATE as f32) as usize / WINDOW;
        let level = if ended { 0. } else { clip.levels.get(window).copied().unwrap_or(0.) };
        line.time = now;
        loudness.set_if_neq(Loudness(level));
        if ended {
            commands.entity(entity).remove::<Sound>();
            commands.trigger(Spoken { entity });
        }
    }
}
