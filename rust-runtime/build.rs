// Links the FishyJoes Iota runtime dylib. FISHYJOES_LIB_DIR names the folder holding
// libFishyJoesIotaRuntime.dylib (and the bound module's dylibs).
fn main() {
    println!("cargo:rerun-if-env-changed=FISHYJOES_LIB_DIR");
    if let Ok(dir) = std::env::var("FISHYJOES_LIB_DIR") {
        println!("cargo:rustc-link-search=native={dir}");
        // rpath for this package's own binaries and tests; apps add their own (cargo does not pass it through dependencies).
        println!("cargo:rustc-link-arg=-Wl,-rpath,{dir}");
    }
    println!("cargo:rustc-link-lib=dylib=FishyJoesIotaRuntime");
}
