fn main() {
    tauri_plugin::Builder::new(&["speak", "stop", "wav", "set_volume"]).build();
}
