use std::env;
use std::path::PathBuf;
use std::process::Command;

fn main() {
    let manifest_dir = PathBuf::from(env::var("CARGO_MANIFEST_DIR").unwrap());
    let out_dir = PathBuf::from(env::var("OUT_DIR").unwrap());

    // Prefer vendored engine/ inside packaged crate, fall back to repo root ../../engine
    let engine_dir = if manifest_dir.join("engine/kt.c").exists() {
        manifest_dir.join("engine")
    } else {
        manifest_dir.join("../../engine").canonicalize().expect("engine directory not found")
    };

    for entry in std::fs::read_dir(&engine_dir).expect("read engine dir") {
        let path = entry.unwrap().path();
        if matches!(path.extension().and_then(|e| e.to_str()), Some("c" | "h" | "inc")) {
            println!("cargo:rerun-if-changed={}", path.display());
        }
    }
    println!("cargo:rerun-if-env-changed=CC");
    println!("cargo:rerun-if-env-changed=AR");

    let target_env = env::var("CARGO_CFG_TARGET_ENV").unwrap_or_default();
    let target_os = env::var("CARGO_CFG_TARGET_OS").unwrap_or_default();
    let srcs = ["kt.c", "g2p.c"];

    if target_env == "msvc" {
        let mut objs = Vec::new();
        for src in srcs {
            let obj = out_dir.join(format!("{src}.obj"));
            let status = Command::new("cl.exe")
                .args(["/nologo", "/c", "/O2", "/fp:precise"])
                .arg(format!("/I{}", engine_dir.display()))
                .arg("/DKT_WEIGHTS=\"kt_weights.h\"")
                .arg(format!("/Fo{}", obj.display()))
                .arg(engine_dir.join(src))
                .status()
                .expect("failed to run cl.exe");
            assert!(status.success(), "cl.exe failed for {src}");
            objs.push(obj);
        }
        let lib_path = out_dir.join("kanti_tiny_engine.lib");
        let mut cmd = Command::new("lib.exe");
        cmd.arg("/nologo").arg(format!("/OUT:{}", lib_path.display()));
        for obj in &objs {
            cmd.arg(obj);
        }
        assert!(cmd.status().expect("failed to run lib.exe").success(), "lib.exe failed");
    } else {
        let cc = env::var("CC").unwrap_or_else(|_| "cc".to_string());
        let ar = env::var("AR").unwrap_or_else(|_| "ar".to_string());
        let mut objs = Vec::new();
        for src in srcs {
            let obj = out_dir.join(format!("{src}.o"));
            let status = Command::new(&cc)
                .args(["-O3", "-std=c99", "-ffp-contract=off", "-fPIC"])
                .arg(format!("-I{}", engine_dir.display()))
                .arg("-DKT_WEIGHTS=\"kt_weights.h\"")
                .arg("-c")
                .arg(engine_dir.join(src))
                .arg("-o")
                .arg(&obj)
                .status()
                .unwrap_or_else(|e| panic!("failed to run {cc}: {e}"));
            assert!(status.success(), "{cc} failed for {src}");
            objs.push(obj);
        }
        let lib_path = out_dir.join("libkanti_tiny_engine.a");
        let mut cmd = Command::new(&ar);
        cmd.args(["rcs"]).arg(&lib_path);
        for obj in &objs {
            cmd.arg(obj);
        }
        assert!(cmd.status().expect("failed to run ar").success(), "ar failed");
    }

    println!("cargo:rustc-link-search=native={}", out_dir.display());
    println!("cargo:rustc-link-lib=static=kanti_tiny_engine");
    if target_os != "windows" && target_os != "none" {
        println!("cargo:rustc-link-lib=m");
    }
}
