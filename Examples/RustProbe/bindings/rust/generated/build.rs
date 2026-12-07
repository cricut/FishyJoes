// Links RustProbe's Iota library. FISHYJOES_LIB_DIR overrides the folder (default: ./lib).
fn main() {
    println!("cargo:rerun-if-env-changed=FISHYJOES_LIB_DIR");
    let dir = std::env::var("FISHYJOES_LIB_DIR")
        .unwrap_or_else(|_| format!("{}/lib", std::env::var("CARGO_MANIFEST_DIR").unwrap()));
    println!("cargo:rustc-link-search=native={dir}");
    println!("cargo:rustc-link-arg=-Wl,-rpath,{dir}");
    println!("cargo:rustc-link-lib=dylib=RustProbe-iota");
}
