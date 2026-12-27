//! UNITECH Remote Suporte: one launcher, several homologated engines.
//!
//! The payload may carry one top-level folder per engine:
//! `x64/` modern engine (Windows 10/11 x64), `arm64/` native Windows on ARM engine,
//! `x86/` legacy engine (Windows 7 SP1 to 10, 32-bit) and `xp/` engine for Windows XP and Vista.
//! The launcher keeps only the files of the engine that fits this computer. A payload without
//! those folders is left untouched.
use std::path::PathBuf;

use crate::bin_reader::{normalize_path, BinaryReader};

pub(crate) const MODERN: &str = "x64";
pub(crate) const ARM64: &str = "arm64";
pub(crate) const LEGACY: &str = "x86";
pub(crate) const XP: &str = "xp";
const ENGINES: [&str; 4] = [MODERN, ARM64, LEGACY, XP];
/// Lets a technician pick another embedded engine when the automatic choice misbehaves on a
/// computer. It can only select an engine shipped inside this launcher that this Windows can run.
const ENGINE_ENV_KEY: &str = "UNITECH_REMOTE_ENGINE";

pub(crate) const UNSUPPORTED_MESSAGE: &str =
    "Este sistema operacional ainda não é compatível com esta versão do UNITECH Remote Suporte.";

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Arch {
    X86,
    X64,
    Arm64,
}

#[derive(Clone, Copy, Debug)]
pub(crate) struct Os {
    pub major: u32,
    pub minor: u32,
    pub build: u32,
    pub arch: Arch,
}

/// Engines this Windows can run, best first.
fn candidates(os: Os) -> Vec<&'static str> {
    let version = (os.major, os.minor);
    if version < (5, 1) {
        return Vec::new();
    }
    // Windows XP, Server 2003 / XP x64 and Vista.
    if version < (6, 1) {
        return vec![XP];
    }
    let mut list = Vec::new();
    match os.arch {
        Arch::Arm64 => {
            list.push(ARM64);
            // Windows 11 on ARM emulates x64; Windows 10 on ARM only emulates x86.
            if os.build >= 22000 {
                list.push(MODERN);
            }
        }
        Arch::X64 if os.major >= 10 => list.push(MODERN),
        _ => {}
    }
    list.push(LEGACY);
    list.push(XP);
    list
}

/// Engine for this Windows among the embedded ones. `Err` when no homologated engine fits.
pub(crate) fn pick(os: Os, available: &[&str], forced: Option<&str>) -> Result<&'static str, ()> {
    let list = candidates(os);
    if let Some(forced) = forced {
        if let Some(engine) = list.iter().find(|e| **e == forced && available.contains(e)) {
            return Ok(engine);
        }
    }
    list.into_iter().find(|e| available.contains(e)).ok_or(())
}

fn variant_of(path: &str) -> Option<&'static str> {
    let key = normalize_path(path);
    ENGINES
        .into_iter()
        .find(|v| key.starts_with(&format!("{}/", v)))
}

fn strip_variant(path: &str) -> String {
    let unified = path.replace('\\', "/");
    let rest = unified.trim_start_matches("./");
    match rest.split_once('/') {
        Some((first, tail)) if ENGINES.contains(&first.to_lowercase().as_str()) => {
            format!("./{}", tail)
        }
        _ => path.to_owned(),
    }
}

/// Keeps only the chosen engine. Returns the extraction directory to use (`None`: default one).
pub(crate) fn apply(reader: &mut BinaryReader, engine: &str, base: Option<PathBuf>) -> Option<PathBuf> {
    reader.files.retain(|f| variant_of(&f.path) == Some(engine));
    for f in reader.files.iter_mut() {
        f.path = strip_variant(&f.path);
    }
    reader.exe = strip_variant(&reader.exe);
    // Every engine but the modern one gets its own directory so engines never mix their files.
    if engine != MODERN {
        let name = std::path::Path::new(&reader.exe.replace('\\', "/"))
            .file_stem()
            .and_then(|s| s.to_str())
            .map(|s| s.trim().to_lowercase())
            .filter(|s| !s.is_empty())?;
        return base.map(|b| b.join(format!("{}-{}", name, engine)));
    }
    None
}

pub(crate) fn available(reader: &BinaryReader) -> Vec<&'static str> {
    ENGINES
        .into_iter()
        .filter(|e| reader.files.iter().any(|f| variant_of(&f.path) == Some(e)))
        .collect()
}

#[cfg(windows)]
pub(crate) fn select(reader: &mut BinaryReader) -> Result<Option<PathBuf>, String> {
    let available = available(reader);
    if available.is_empty() {
        return Ok(None);
    }
    let os = os();
    let forced = std::env::var(ENGINE_ENV_KEY).ok().map(|v| v.trim().to_lowercase());
    let engine = pick(os, &available, forced.as_deref()).map_err(|_| UNSUPPORTED_MESSAGE.to_owned())?;
    println!("windows {:?}, engine {}", os, engine);
    crate::diag::log(&format!("windows {:?}, motores embutidos {:?}, motor escolhido {}", os, available, engine));
    Ok(apply(reader, engine, crate::local_data_dir()))
}

/// Windows XP, Vista and 7: started without usable standard handles and prone to silent failures.
#[cfg(windows)]
pub(crate) fn is_legacy_windows() -> bool {
    let os = os();
    os.major != 0 && (os.major < 6 || (os.major == 6 && os.minor < 2))
}

#[cfg(windows)]
fn os() -> Os {
    use windows::{
        Wdk::System::SystemServices::RtlGetVersion, Win32::System::SystemInformation::OSVERSIONINFOW,
    };
    let mut os = Os { major: 0, minor: 0, build: 0, arch: native_arch() };
    unsafe {
        let mut info = OSVERSIONINFOW::default();
        info.dwOSVersionInfoSize = std::mem::size_of::<OSVERSIONINFOW>() as u32;
        if RtlGetVersion(&mut info).is_ok() {
            os.major = info.dwMajorVersion;
            os.minor = info.dwMinorVersion;
            os.build = info.dwBuildNumber;
        }
    }
    os
}

/// Native processor architecture, even when this 32-bit launcher runs under emulation.
#[cfg(windows)]
fn native_arch() -> Arch {
    use winapi::um::{
        libloaderapi::{GetModuleHandleA, GetProcAddress},
        processthreadsapi::GetCurrentProcess,
    };
    unsafe {
        // IsWow64Process2 only exists on Windows 10 1511 and later: resolve it at run time.
        let kernel32 = GetModuleHandleA(b"kernel32.dll\0".as_ptr() as _);
        let f = GetProcAddress(kernel32, b"IsWow64Process2\0".as_ptr() as _);
        if !f.is_null() {
            let f: unsafe extern "system" fn(*mut core::ffi::c_void, *mut u16, *mut u16) -> i32 =
                std::mem::transmute(f);
            let (mut process, mut native) = (0u16, 0u16);
            if f(GetCurrentProcess() as _, &mut process, &mut native) != 0 {
                match native {
                    0xAA64 => return Arch::Arm64,
                    0x8664 => return Arch::X64,
                    0x014c => return Arch::X86,
                    _ => {}
                }
            }
        }
        if cfg!(target_pointer_width = "64") {
            return Arch::X64;
        }
        let mut wow64 = 0;
        if winapi::um::wow64apiset::IsWow64Process(GetCurrentProcess(), &mut wow64) != 0 && wow64 != 0 {
            Arch::X64
        } else {
            Arch::X86
        }
    }
}

/// The extraction splash decodes its image with WIC, which Windows XP x64 / SP2 may lack.
/// windowscodecs.dll is delay-loaded in the XP build, so it is only used when present.
#[cfg(windows)]
pub(crate) fn splash_supported() -> bool {
    unsafe { !winapi::um::libloaderapi::LoadLibraryA(b"windowscodecs.dll\0".as_ptr() as _).is_null() }
}

#[cfg(windows)]
pub(crate) fn show_error(message: &str) {
    let wide = |s: &str| s.encode_utf16().chain(std::iter::once(0)).collect::<Vec<u16>>();
    unsafe {
        winapi::um::winuser::MessageBoxW(
            std::ptr::null_mut(),
            wide(message).as_ptr(),
            wide("UNITECH Remote Suporte").as_ptr(),
            winapi::um::winuser::MB_OK | winapi::um::winuser::MB_ICONERROR,
        );
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn os(major: u32, minor: u32, build: u32, arch: Arch) -> Os {
        Os { major, minor, build, arch }
    }
    const ALL: [&str; 4] = [MODERN, ARM64, LEGACY, XP];

    #[test]
    fn picks_the_engine_for_each_windows() {
        assert_eq!(pick(os(10, 0, 19045, Arch::X64), &ALL, None), Ok(MODERN)); // 10 x64
        assert_eq!(pick(os(10, 0, 22631, Arch::X64), &ALL, None), Ok(MODERN)); // 11 x64
        assert_eq!(pick(os(10, 0, 19045, Arch::X86), &ALL, None), Ok(LEGACY)); // 10 x86
        assert_eq!(pick(os(10, 0, 22631, Arch::Arm64), &ALL, None), Ok(ARM64)); // 11 ARM64
        assert_eq!(pick(os(6, 3, 9600, Arch::X64), &ALL, None), Ok(LEGACY)); // 8.1 x64
        assert_eq!(pick(os(6, 2, 9200, Arch::X86), &ALL, None), Ok(LEGACY)); // 8 x86
        assert_eq!(pick(os(6, 1, 7601, Arch::X86), &ALL, None), Ok(LEGACY)); // 7 x86
        assert_eq!(pick(os(6, 1, 7601, Arch::X64), &ALL, None), Ok(LEGACY)); // 7 x64
        assert_eq!(pick(os(6, 0, 6002, Arch::X64), &ALL, None), Ok(XP)); // Vista
        assert_eq!(pick(os(5, 1, 2600, Arch::X86), &ALL, None), Ok(XP)); // XP x86
        assert_eq!(pick(os(5, 2, 3790, Arch::X64), &ALL, None), Ok(XP)); // XP x64
        assert_eq!(pick(os(5, 0, 2195, Arch::X86), &ALL, None), Err(())); // 2000
    }

    #[test]
    fn falls_back_to_an_embedded_engine_that_can_run() {
        let no_arm = [MODERN, LEGACY];
        assert_eq!(pick(os(10, 0, 22631, Arch::Arm64), &no_arm, None), Ok(MODERN)); // 11 ARM: x64 emulation
        assert_eq!(pick(os(10, 0, 19045, Arch::Arm64), &no_arm, None), Ok(LEGACY)); // 10 ARM: x86 only
        assert_eq!(pick(os(5, 1, 2600, Arch::X86), &no_arm, None), Err(())); // no XP engine embedded
        assert_eq!(pick(os(6, 1, 7601, Arch::X86), &[MODERN, XP], None), Ok(XP));
    }

    #[test]
    fn a_forced_engine_never_leaves_the_supported_set() {
        assert_eq!(pick(os(10, 0, 19045, Arch::X64), &ALL, Some("x86")), Ok(LEGACY));
        assert_eq!(pick(os(10, 0, 19045, Arch::X64), &ALL, Some("xp")), Ok(XP));
        assert_eq!(pick(os(6, 1, 7601, Arch::X64), &ALL, Some("x64")), Ok(LEGACY));
        assert_eq!(pick(os(10, 0, 19045, Arch::X86), &ALL, Some("x64")), Ok(LEGACY));
        assert_eq!(pick(os(10, 0, 19045, Arch::X64), &ALL, Some("other")), Ok(MODERN));
        assert_eq!(pick(os(5, 1, 2600, Arch::X86), &ALL, Some("x86")), Ok(XP));
    }

    #[test]
    fn strips_only_the_engine_folder() {
        assert_eq!(strip_variant(".\\x86\\UNITECH-Remote.exe"), "./UNITECH-Remote.exe");
        assert_eq!(strip_variant("./xp/sciter.dll"), "./sciter.dll");
        assert_eq!(strip_variant("./x64/data/app.so"), "./data/app.so");
        assert_eq!(strip_variant("./data/x86/file"), "./data/x86/file");
        assert_eq!(variant_of(".\\X64\\a.dll"), Some(MODERN));
        assert_eq!(variant_of("./arm64/a.dll"), Some(ARM64));
        assert_eq!(variant_of("./data/a.dll"), None);
    }
}
