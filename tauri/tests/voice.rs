// cargo test                                 the voice, with no sound
// cargo test -- --ignored                    also plays a line at volume 0 on the real sound output
use std::path::Path;
use std::time::{Duration, Instant};
use tauri::async_runtime::block_on;
use tauri::test::{mock_builder, mock_context, noop_assets, MockRuntime};
use tauri_plugin_kanti_tts::{Error, KantiExt};

fn app() -> tauri::App<MockRuntime> {
    mock_builder()
        .plugin(tauri_plugin_kanti_tts::init())
        .build(mock_context(noop_assets()))
        .unwrap()
}

fn sum(samples: &[u8]) -> u32 {
    samples.iter().fold(2166136261, |sum: u32, b| (sum ^ *b as u32).wrapping_mul(16777619))
}

#[test]
fn fifty_sentences_equal_every_other_kanti() {
    let app = app();
    let test = Path::new(env!("CARGO_MANIFEST_DIR")).join("../test");
    let sentences = std::fs::read_to_string(test.join("sentences.txt")).unwrap();
    let expected = std::fs::read_to_string(test.join("expected.txt")).unwrap();
    let mut equal = 0;
    for (text, want) in sentences.lines().zip(expected.lines()) {
        let want: Vec<usize> = want.split_whitespace().map(|n| n.parse().unwrap()).collect();
        let wav = app.kanti().wav(text, None).unwrap();
        assert_eq!(&wav[..4], b"RIFF");
        assert_eq!((wav.len() - 44) / 2, want[1], "{text}");
        assert_eq!(sum(&wav[44..]) as usize, want[2], "{text}");
        equal += 1;
    }
    assert_eq!(equal, 50);
}

#[test]
fn a_text_without_words_is_an_error() {
    let app = app();
    assert!(matches!(app.kanti().wav("  ", None), Err(Error::Text(_))));
    assert!(matches!(block_on(app.kanti().speak("  ")).unwrap(), Err(Error::Text(_))));
}

#[test]
#[ignore = "needs a sound output"]
fn plays_to_the_end_and_stops() {
    let app = app();
    app.kanti().set_volume(0.0);

    let start = Instant::now();
    assert_eq!(block_on(app.kanti().speak("Your app is ready.")).unwrap(), Ok(true));
    let took = start.elapsed();
    let wav = app.kanti().wav("Your app is ready.", None).unwrap();
    let length = Duration::from_secs_f64((wav.len() - 44) as f64 / 48000.0);
    println!("{length:?} of speech took {took:?}");
    assert!(took > length.mul_f64(0.9) && took < length + Duration::from_secs(3));

    let long = "This is a long line, and somebody will press stop before it ends. ".repeat(4);
    let line = app.kanti().speak(long.clone());
    std::thread::sleep(Duration::from_millis(1500));
    let start = Instant::now();
    app.kanti().stop();
    assert_eq!(block_on(line).unwrap(), Ok(false));
    println!("silent {:?} after stop", start.elapsed());
    assert!(start.elapsed() < Duration::from_millis(300));

    let first = app.kanti().speak(long);
    std::thread::sleep(Duration::from_millis(500));
    let second = app.kanti().speak("Second.");
    assert_eq!(block_on(first).unwrap(), Ok(false));
    assert_eq!(block_on(second).unwrap(), Ok(true));
}
