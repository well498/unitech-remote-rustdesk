#[cfg(windows)]
fn build_windows() {
    let file = "src/platform/windows.cc";
    let file2 = "src/platform/windows_delete_test_cert.cc";
    let mut build = cc::Build::new();
    if !cfg!(feature = "flutter") {
        build.cpp(true).std("c++17").define("RUSTDESK_SCITER", None);
        println!("cargo:rerun-if-changed=flutter/windows/runner/service_control.h");
    }
    build.file(file).file(file2).compile("windows");
    println!("cargo:rustc-link-lib=WtsApi32");
    println!("cargo:rerun-if-changed={}", file);
    println!("cargo:rerun-if-changed={}", file2);
}

#[cfg(target_os = "macos")]
fn build_mac() {
    let file = "src/platform/macos.mm";
    let mut b = cc::Build::new();
    if let Ok(os_version::OsVersion::MacOS(v)) = os_version::detect() {
        let v = v.version;
        if v.contains("10.14") {
            b.flag("-DNO_InputMonitoringAuthStatus=1");
        }
    }
    b.flag("-std=c++17").file(file).compile("macos");
    println!("cargo:rerun-if-changed={}", file);
}

#[cfg(all(windows, feature = "inline"))]
fn build_manifest() {
    use std::io::Write;
    if std::env::var("PROFILE").unwrap() == "release" {
        let mut res = winres::WindowsResource::new();
        res.set_icon("res/icon.ico")
            .set_language(winapi::um::winnt::MAKELANGID(
                winapi::um::winnt::LANG_ENGLISH,
                winapi::um::winnt::SUBLANG_ENGLISH_US,
            ))
            .set_manifest_file("res/manifest.xml");
        match res.compile() {
            Err(e) => {
                write!(std::io::stderr(), "{}", e).unwrap();
                std::process::exit(1);
            }
            Ok(_) => {}
        }
    }
}

// bionic only exports getifaddrs()/freeifaddrs() from API 24, while the jniLibs
// are built against the API 21 sysroot (flutter/ndk_*.sh). webrtc-util calls
// them, so without this the android link fails on undefined symbols.
fn build_android_ifaddrs() {
    let file = "src/platform/android_ifaddrs.c";
    cc::Build::new().file(file).compile("android_ifaddrs");
    println!("cargo:rerun-if-changed={}", file);
}

fn install_android_deps() {
    let target_os = std::env::var("CARGO_CFG_TARGET_OS").unwrap();
    if target_os != "android" {
        return;
    }
    let mut target_arch = std::env::var("CARGO_CFG_TARGET_ARCH").unwrap();
    if target_arch == "x86_64" {
        target_arch = "x64".to_owned();
    } else if target_arch == "x86" {
        target_arch = "x86".to_owned();
    } else if target_arch == "aarch64" {
        target_arch = "arm64".to_owned();
    } else {
        target_arch = "arm".to_owned();
    }
    let target = format!("{}-android", target_arch);
    let vcpkg_root = std::env::var("VCPKG_ROOT").unwrap();
    let mut path: std::path::PathBuf = vcpkg_root.into();
    if let Ok(vcpkg_root) = std::env::var("VCPKG_INSTALLED_ROOT") {
        path = vcpkg_root.into();
    } else {
        path.push("installed");
    }
    path.push(target);
    println!(
        "cargo:rustc-link-search={}",
        path.join("lib").to_str().unwrap()
    );
    println!("cargo:rustc-link-lib=ndk_compat");
    println!("cargo:rustc-link-lib=c++");
    println!("cargo:rustc-link-lib=OpenSLES");
}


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
    // Only the main program: the helper console programs (naming, service) are not shipped.
    println!("cargo:rustc-link-arg-bin=rustdesk={}", obj);
    println!("cargo:rustc-link-arg-bin=rustdesk=/SUBSYSTEM:WINDOWS,5.01");
    for dll in delay_load {
        println!("cargo:rustc-link-arg-bin=rustdesk=/DELAYLOAD:{}", dll);
    }
    if !delay_load.is_empty() {
        println!("cargo:rustc-link-arg-bin=rustdesk=delayimp.lib");
    }
    // Linker map, kept beside the build (not shipped): turns the code offsets of a fatal error
    // report into function names.
    if let Ok(dir) = std::env::var("CARGO_MANIFEST_DIR") {
        println!("cargo:rustc-link-arg-bin=rustdesk=/MAP:{}\\target\\xp-engine.map", dir);
    }
    // Windows XP gives no thread-local storage to a DLL loaded with LoadLibrary, and sciter.dll
    // uses it: loaded that way its thread-local variables land on top of the program's own.
    // Importing one function makes sciter.dll a load-time dependency, which XP handles correctly.
    {
        let out = std::path::PathBuf::from(std::env::var("OUT_DIR").unwrap());
        let def = out.join("sciter_xp_import.def");
        std::fs::write(&def, "LIBRARY sciter.dll\r\nEXPORTS\r\n  SciterAPI\r\n").unwrap();
        let target = std::env::var("TARGET").unwrap();
        let mut lib = cc::windows_registry::find(&target, "lib.exe").expect("lib.exe not found");
        let status = lib
            .arg("/nologo")
            .arg("/machine:x86")
            .arg(format!("/def:{}", def.display()))
            .arg(format!("/out:{}", out.join("sciter_xp_import.lib").display()))
            .status()
            .expect("failed to run lib.exe");
        assert!(status.success(), "lib.exe failed to create the sciter.dll import library");
        println!("cargo:rustc-link-search=native={}", out.display());
        println!("cargo:rustc-cfg=unitech_xp_sciter_import");
    }
    // Linker map of the XP engine, to resolve the addresses of its fatal error report.
    println!("cargo:rustc-link-arg-bin=rustdesk=/MAP:rustdesk-xp.map");
    // Import shims for the APIs that neither Windows XP nor YY-Thunks provide.
    println!("cargo:rerun-if-changed=unitech/xp/shims.c");
    println!("cargo:rerun-if-changed=unitech/xp/shims.asm");
    for object in cc::Build::new()
        .file("unitech/xp/shims.c")
        .file("unitech/xp/shims.asm")
        .compile_intermediates()
    {
        println!("cargo:rustc-link-arg-bin=rustdesk={}", object.display());
    }
}

fn main() {
    hbb_common::gen_version();
    unitech_xp_thunks(&["d3d11.dll", "dxgi.dll", "dwmapi.dll", "sas.dll", "pdh.dll", "winspool.drv"]);
    install_android_deps();
    #[cfg(all(windows, feature = "inline"))]
    build_manifest();
    #[cfg(windows)]
    build_windows();
    let target_os = std::env::var("CARGO_CFG_TARGET_OS").unwrap();
    if target_os == "macos" {
        #[cfg(target_os = "macos")]
        build_mac();
        println!("cargo:rustc-link-lib=framework=ApplicationServices");
    }
    if target_os == "android" {
        build_android_ifaddrs();
    }
    println!("cargo:rerun-if-changed=build.rs");
}
