fn main() {
    let dir = format!("{}/../generated/lib", std::env::var("CARGO_MANIFEST_DIR").unwrap());
    println!("cargo:rustc-link-arg=-Wl,-rpath,{dir}");
}
