use std::{env, fs, path::Path};

fn main() {
    let out = env::var("OUT_DIR").unwrap();
    println!("cargo:rustc-link-search={}", env::var("CARGO_MANIFEST_DIR").unwrap());
    println!("cargo:rerun-if-env-changed=PART");
    let rows = |name: &str| -> Vec<String> {
        let path = format!("../../../test/{name}");
        println!("cargo:rerun-if-changed={path}");
        fs::read_to_string(path).unwrap().lines().map(str::to_owned).collect()
    };
    let part: usize = env::var("PART").map_or(0, |p| p.parse().unwrap());
    let mut code = String::from("static ROWS: &[(&core::ffi::CStr, usize, u32)] = &[\n");
    for (i, (text, want)) in rows("sentences.txt").iter().zip(rows("expected.txt")).enumerate() {
        let want: Vec<&str> = want.split_whitespace().collect();
        // PART=1 and PART=2 speak one half each, so that two emulators can share the work.
        if part == 0 || i % 2 == part - 1 {
            code += &format!("(c{text:?}, {}, {}),\n", want[1], want[2]);
        }
    }
    fs::write(Path::new(&out).join("rows.rs"), code + "];").unwrap();
}
