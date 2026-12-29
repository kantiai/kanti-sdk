use std::{env, path::PathBuf, process::Command};

fn command(tool: &str, default: &str, cross: bool) -> Command {
    let name = env::var(tool).unwrap_or_else(|_| {
        assert!(!cross, "Set {tool} to your target tool and CFLAGS to the CPU and ABI flags");
        default.into()
    });
    Command::new(name)
}

fn run(mut cmd: Command) {
    assert!(cmd.status().expect("C tool missing").success(), "{cmd:?} failed");
}

fn main() {
    let target = env::var("TARGET").unwrap();
    let cross = env::var("HOST").unwrap() != target;
    let src = if std::path::Path::new("native").exists() {
        "native"
    } else {
        "../../arduino/KantiTTS/src"
    };
    let dir = PathBuf::from(env::var_os("OUT_DIR").unwrap());
    let mut ar = command("AR", "ar", cross);
    ar.arg("crs").arg(dir.join("libkanti_tts_embedded.a"));
    for var in ["CC", "AR", "CFLAGS"] {
        println!("cargo:rerun-if-env-changed={var}");
    }
    println!("cargo:rerun-if-changed={src}");
    for name in ["voice.c", "kanti.c", "engine/g2p.c", "rv.S"] {
        let obj = dir.join(format!("{}.o", name.replace('/', "_")));
        let mut cc = command("CC", "cc", cross);
        cc.args(env::var("CFLAGS").unwrap_or_default().split_whitespace());
        if name.ends_with(".c") {
            cc.args(["-std=gnu99", "-O2", "-fwrapv", "-fno-strict-aliasing",
                     "-fno-fast-math", "-ffp-contract=off", "-DKT_WEIGHTS=\"kt_weights.h\""]);
        }
        if env::var_os("CARGO_FEATURE_COMPACT").is_some() {
            cc.arg("-DKANTI_COMPACT");
        }
        cc.arg("-I").arg(src).arg("-c").arg(format!("{src}/{name}")).arg("-o").arg(&obj);
        run(cc);
        ar.arg(obj);
    }
    run(ar);
    println!("cargo:rustc-link-search=native={}", dir.display());
    println!("cargo:rustc-link-lib=static=kanti_tts_embedded");
}
