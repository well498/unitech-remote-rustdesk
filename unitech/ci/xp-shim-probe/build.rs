fn main() {
    for object in cc::Build::new()
        .file("../../xp/shims.c")
        .file("../../xp/shims.asm")
        .compile_intermediates()
    {
        println!("cargo:warning=shim object {}", object.display());
        println!("cargo:rustc-link-arg-bins={}", object.display());
    }
    println!("cargo:rustc-link-arg-bins=/MAP:probe.map");
    println!("cargo:rustc-link-arg-bins=/VERBOSE:LIB");
}
