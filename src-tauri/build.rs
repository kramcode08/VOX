use std::{env, path::PathBuf, process::Command};
fn main() {
    tauri_build::build();
    println!("cargo:rerun-if-changed=../native");
    let out = PathBuf::from(env::var("OUT_DIR").unwrap());
    let mut swift = Command::new("swiftc");
    swift
        .args([
            "-swift-version",
            "5",
            "-O",
            "-whole-module-optimization",
            "-emit-library",
            "-static",
            "-module-name",
            "VoxNative",
            "-target",
            "arm64-apple-macosx14.0",
            "-o",
        ])
        .arg(out.join("libVoxNative.a"));
    for file in std::fs::read_dir("../native").unwrap() {
        let path = file.unwrap().path();
        if path.extension().is_some_and(|e| e == "swift") {
            swift.arg(path);
        }
    }
    assert!(swift.status().unwrap().success());
    let result = Command::new("xcrun")
        .args(["--find", "swiftc"])
        .output()
        .unwrap();
    let path = PathBuf::from(String::from_utf8(result.stdout).unwrap().trim());
    println!("cargo:rustc-link-search=native={}", out.display());
    println!(
        "cargo:rustc-link-search=native={}",
        path.parent().unwrap().join("../lib/swift/macosx").display()
    );
    println!("cargo:rustc-link-search=native=/usr/lib/swift");
    println!("cargo:rustc-link-lib=static=VoxNative");
    println!("cargo:rustc-link-arg=-Wl,-rpath,/usr/lib/swift");
}
