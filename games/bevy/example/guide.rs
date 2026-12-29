use bevy::prelude::*;
use kanti_tts::{speak, Clip, Task};

#[derive(Default)]
struct Guide {
    pending: Option<Task<Clip>>,
    levels: Vec<f32>,
    elapsed: f32,
    mouth: f32,
}
fn start(mut guide: NonSendMut<Guide>) {
    guide.pending = Some(speak("The lighthouse is straight ahead."));
}
fn update(mut commands: Commands, mut guide: NonSendMut<Guide>,
          mut audio: ResMut<Assets<AudioSource>>, time: Res<Time>) {
    if let Some(result) = guide.pending.as_ref().and_then(|r| r.try_recv().ok()) {
        guide.pending = None;
        let clip = result.expect("Enter English text");
        let handle = audio.add(AudioSource { bytes: clip.wav.into() });
        commands.spawn((AudioPlayer::new(handle), PlaybackSettings::DESPAWN));
        guide.levels = clip.levels;
        guide.elapsed = 0.0;
    }
    guide.mouth = guide.levels.get((guide.elapsed*50.) as usize).copied().unwrap_or(0.);
    guide.elapsed += time.delta_secs();
}
fn main() {
    App::new().add_plugins(DefaultPlugins).insert_non_send_resource(Guide::default())
        .add_systems(Startup,start).add_systems(Update,update).run();
}
