use std::{env, path::Path};

fn main() {
    let src = if Path::new("native").exists() { "native" } else { "../../arduino/KantiTTS/src" };
    println!("cargo:rerun-if-changed={src}");
    println!("cargo:rerun-if-changed=bare");
    let mut c = cc::Build::new();
    c.include(src)
        .files(["voice.c", "kanti.c", "engine/g2p.c", "rv.S"].map(|f| format!("{src}/{f}")))
        .define("KT_WEIGHTS", "\"kt_weights.h\"")
        .std("gnu99")
        .opt_level(2)
        .flag("-fwrapv")
        .flag("-fno-strict-aliasing")
        .flag("-fno-fast-math")
        .flag("-ffp-contract=off")
        // GCC for bare Arm makes small enums one byte. Rust reads the status as a C int.
        .flag("-fno-short-enums")
        .warnings(false);
    if env::var_os("CARGO_FEATURE_COMPACT").is_some() {
        c.define("KANTI_COMPACT", None);
    }
    // A target without an operating system has no C library. The voice needs only a few string functions.
    if env::var("CARGO_CFG_TARGET_OS").unwrap() == "none" {
        c.flag("-ffreestanding").include("bare").file("bare/string.c");
    }
    c.compile("kanti_tts_embedded");
}
