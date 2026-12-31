//! A real Bevy app with Bevy's own audio. It is muted, so it makes no noise.
use bevy::audio::AudioPlugin;
use bevy::prelude::*;
use bevy_kanti_tts::prelude::*;
use std::time::{Duration, Instant};

#[derive(Resource, Default)]
struct Heard {
    ended: usize,
    failed: usize,
}

fn game() -> App {
    let mut app = App::new();
    app.add_plugins((MinimalPlugins, AssetPlugin::default(), AudioPlugin::default(), KantiPlugin))
        .init_resource::<Heard>()
        .add_observer(|_: On<Spoken>, mut heard: ResMut<Heard>| heard.ended += 1)
        .add_observer(|_: On<SayFailed>, mut heard: ResMut<Heard>| heard.failed += 1);
    app
}

fn run_until(app: &mut App, what: &str, mut done: impl FnMut(&mut App) -> bool) {
    let start = Instant::now();
    while !done(app) {
        assert!(start.elapsed() < Duration::from_secs(20), "no {what} after 20 seconds");
        app.update();
        std::thread::sleep(Duration::from_millis(4));
    }
}

fn checksum(bytes: &[u8]) -> u32 {
    bytes.iter().fold(2166136261, |h, b| (h ^ *b as u32).wrapping_mul(16777619))
}

#[test]
fn fifty_lines_match_sample_by_sample() {
    let mut app = game();
    let npc = app.world_mut().spawn(PlaybackSettings::ONCE.muted()).id();
    let mut count = 0;
    let lines = include_str!("sentences.txt").lines().zip(include_str!("expected.txt").lines());
    for (i, (text, expected)) in lines.enumerate() {
        app.world_mut().entity_mut(npc).insert(Say::new(text));
        app.update();
        assert!(app.world().get::<AudioPlayer>(npc).is_none(), "the old line stops");
        run_until(&mut app, text, |app| app.world().get::<AudioPlayer>(npc).is_some());
        let sound = app.world().get::<AudioPlayer>(npc).unwrap().0.clone();
        let wav = &app.world().resource::<Assets<AudioSource>>().get(&sound).unwrap().bytes;
        let pcm = &wav[44..];
        assert_eq!(format!("{} {} {}", i + 1, pcm.len() / 2, checksum(pcm)), expected);
        count += 1;
    }
    assert_eq!(count, 50);
}

#[test]
fn a_line_plays_to_its_end_and_moves_the_mouth() {
    let mut app = game();
    let npc = app.world_mut().spawn((Say::new("Welcome home."), PlaybackSettings::ONCE.muted())).id();
    let mut peak = 0f32;
    let mut with_sound_card = false;
    run_until(&mut app, "end of the line", |app| {
        peak = peak.max(app.world().get::<Loudness>(npc).unwrap().0);
        with_sound_card |= app.world().get::<AudioSink>(npc).is_some();
        app.world().resource::<Heard>().ended == 1
    });
    app.update();
    println!("sound card: {with_sound_card}, mouth peak {peak:.2}");
    assert!(peak > 0.3, "peak {peak}");
    assert_eq!(app.world().get::<Loudness>(npc), Some(&Loudness(0.)));
    assert!(app.world().get::<AudioPlayer>(npc).is_none());
}

#[test]
fn stop_blank_and_gone() {
    let mut app = game();
    let quiet = PlaybackSettings::ONCE.muted();
    let npc = app.world_mut().spawn((Say::new("This line is cut short."), quiet)).id();
    run_until(&mut app, "sound", |app| app.world().get::<Loudness>(npc).unwrap().0 > 0.);
    app.world_mut().entity_mut(npc).remove::<Say>();
    app.update();
    app.update();
    assert!(app.world().get::<AudioPlayer>(npc).is_none());
    assert_eq!(app.world().get::<Loudness>(npc), Some(&Loudness(0.)));

    app.world_mut().entity_mut(npc).insert(Say::new("  "));
    run_until(&mut app, "failure", |app| app.world().resource::<Heard>().failed == 1);

    let other = app.world_mut().spawn((Say::new("Nobody hears this."), quiet)).id();
    app.update();
    app.world_mut().despawn(other);
    for _ in 0..50 {
        app.update();
        std::thread::sleep(Duration::from_millis(4));
    }
    assert_eq!(app.world().resource::<Heard>().ended, 0);
}
