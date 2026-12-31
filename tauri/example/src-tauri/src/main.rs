#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use std::time::Duration;
use tauri::{AppHandle, Builder, Runtime};
use tauri_plugin_kanti_tts::KantiExt;

/// Speaks later, also when the window is hidden by then.
#[tauri::command]
fn remind<R: Runtime>(app: AppHandle<R>, text: String, seconds: u64) {
    std::thread::spawn(move || {
        std::thread::sleep(Duration::from_secs(seconds));
        app.kanti().speak(text);
    });
}

fn kettle<R: Runtime>(builder: Builder<R>) -> Builder<R> {
    builder
        .plugin(tauri_plugin_kanti_tts::init())
        .invoke_handler(tauri::generate_handler![remind])
}

fn main() {
    kettle(Builder::default())
        .run(tauri::generate_context!())
        .expect("Could not open Kettle");
}

#[cfg(test)]
mod tests;
