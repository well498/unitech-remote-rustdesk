// UNITECH: Windows XP/Vista build. The workflow sets UNITECH_YY_THUNKS (the YY-Thunks object
// for Windows XP) and UNITECH_VC_LTL (VC-LTL5 library folder for 5.1.2600.0/Win32). YY-Thunks
// supplies the Windows APIs that XP lacks; the image is marked as subsystem 5.01.
fn unitech_xp_thunks(delay_load: &[&str]) {
    println!("cargo:rerun-if-env-changed=UNITECH_YY_THUNKS");
    println!("cargo:rerun-if-env-changed=UNITECH_VC_LTL");
    let Ok(obj) = std::env::var("UNITECH_YY_THUNKS") else {
        return;
    };
    if std::env::var("CARGO_CFG_TARGET_ARCH").as_deref() != Ok("x86") {
        return;
    }
    if obj.is_empty() {
        return;
    }
    // VC-LTL5 is optional: without it the static MSVC runtime is used and YY-Thunks alone
    // covers what that runtime needs from newer Windows versions.
    if let Some(ltl) = std::env::var("UNITECH_VC_LTL").ok().filter(|v| !v.is_empty()) {
        println!("cargo:rustc-link-search={}", ltl);
    }
    println!("cargo:rustc-link-arg-bins={}", obj);
    println!("cargo:rustc-link-arg-bins=/SUBSYSTEM:WINDOWS,5.01");
    for dll in delay_load {
        println!("cargo:rustc-link-arg-bins=/DELAYLOAD:{}", dll);
    }
    if !delay_load.is_empty() {
        println!("cargo:rustc-link-arg-bins=delayimp.lib");
    }
    // Import shims for the APIs that neither Windows XP nor YY-Thunks provide (SHCreateMemStream
    // is used by the splash image decoder).
    #[cfg(windows)]
    {
        println!("cargo:rerun-if-changed=../../unitech/xp/shims.c");
        println!("cargo:rerun-if-changed=../../unitech/xp/shims.asm");
        for object in cc::Build::new()
            .file("../../unitech/xp/shims.c")
            .file("../../unitech/xp/shims.asm")
            .compile_intermediates()
        {
            println!("cargo:rustc-link-arg-bins={}", object.display());
        }
    }
}

fn main() {
    unitech_xp_thunks(&["windowscodecs.dll"]);
    #[cfg(windows)]
    {
        use std::io::Write;
        let mut res = winres::WindowsResource::new();
        res.set_icon("../../res/icon.ico")
            .set_language(winapi::um::winnt::MAKELANGID(
                winapi::um::winnt::LANG_ENGLISH,
                winapi::um::winnt::SUBLANG_ENGLISH_US,
            ))
            .set_manifest_file("../../res/manifest.xml");
        match res.compile() {
            Err(e) => {
                write!(std::io::stderr(), "{}", e).unwrap();
                std::process::exit(1);
            }
            Ok(_) => {}
        }
    }
}
