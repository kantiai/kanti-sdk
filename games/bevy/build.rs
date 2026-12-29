fn main() {
    let root = std::path::PathBuf::from(std::env::var_os("CARGO_MANIFEST_DIR").unwrap());
    let dir=root.join("../native/build").canonicalize().expect("Run sh native/objects.sh in the games folder");
    println!("cargo:rustc-link-search=native={}",dir.display());
    println!("cargo:rustc-link-lib=static=kanti");
    println!("cargo:rerun-if-changed={}/libkanti.a",dir.display());
}
