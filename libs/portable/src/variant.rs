//! UNITECH Remote Suporte: one launcher, two homologated engines.
//!
//! When the payload carries the top-level folders `x64/` (modern engine) and `x86/` (legacy
//! engine for older Windows and 32-bit systems), the launcher keeps only the files of the engine
//! that fits this computer. A payload without those folders is left untouched.
use std::path::PathBuf;

use crate::bin_reader::{normalize_path, BinaryReader};

pub(crate) const MODERN: &str = "x64";
pub(crate) const LEGACY: &str = "x86";
/// Lets a technician pick the other embedded engine (`x86` or `x64`) when the automatic choice
/// misbehaves on a computer. It can only select an engine shipped inside this launcher.
const ENGINE_ENV_KEY: &str = "UNITECH_REMOTE_ENGINE";

pub(crate) const UNSUPPORTED_MESSAGE: &str =
    "Este sistema operacional não é compatível com o UNITECH Remote Suporte.\n\nRequisito mínimo: Windows 7 SP1.";

/// Engine for a Windows version and native architecture. `Err` when no homologated engine exists.
pub(crate) fn pick(major: u32, minor: u32, native_x64: bool, forced: Option<&str>) -> Result<&'static str, ()> {
    if (major, minor) < (6, 1) {
        return Err(());
    }
    let automatic = if native_x64 && major >= 10 { MODERN } else { LEGACY };
    Ok(match forced {
        Some(LEGACY) => LEGACY,
        // The modern engine is 64-bit only: the request is ignored on a 32-bit Windows.
        Some(MODERN) if native_x64 => MODERN,
        _ => automatic,
    })
}

fn variant_of(path: &str) -> Option<&'static str> {
    let key = normalize_path(path);
    [MODERN, LEGACY]
        .into_iter()
        .find(|v| key.starts_with(&format!("{}/", v)))
}

fn strip_variant(path: &str) -> String {
    let unified = path.replace('\\', "/");
    let rest = unified.trim_start_matches("./");
    match rest.split_once('/') {
        Some((first, tail)) if [MODERN, LEGACY].contains(&first.to_lowercase().as_str()) => {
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
    // The legacy engine gets its own directory so the two engines never mix their files.
    if engine == LEGACY {
        let name = std::path::Path::new(&reader.exe.replace('\\', "/"))
            .file_stem()
            .and_then(|s| s.to_str())
            .map(|s| s.trim().to_lowercase())
            .filter(|s| !s.is_empty())?;
        return base.map(|b| b.join(format!("{}-x86", name)));
    }
    None
}

pub(crate) fn has_variants(reader: &BinaryReader) -> bool {
    reader.files.iter().any(|f| variant_of(&f.path).is_some())
}

#[cfg(windows)]
pub(crate) fn select(reader: &mut BinaryReader) -> Result<Option<PathBuf>, String> {
    if !has_variants(reader) {
        return Ok(None);
    }
    let (major, minor) = os_version();
    let forced = std::env::var(ENGINE_ENV_KEY).ok().map(|v| v.trim().to_lowercase());
    let engine = pick(major, minor, native_x64(), forced.as_deref())
        .map_err(|_| UNSUPPORTED_MESSAGE.to_owned())?;
    println!("windows {}.{}, engine {}", major, minor, engine);
    Ok(apply(reader, engine, dirs::data_local_dir()))
}

#[cfg(windows)]
fn os_version() -> (u32, u32) {
    use windows::{
        Wdk::System::SystemServices::RtlGetVersion, Win32::System::SystemInformation::OSVERSIONINFOW,
    };
    unsafe {
        let mut info = OSVERSIONINFOW::default();
        info.dwOSVersionInfoSize = std::mem::size_of::<OSVERSIONINFOW>() as u32;
        if RtlGetVersion(&mut info).is_ok() {
            return (info.dwMajorVersion, info.dwMinorVersion);
        }
    }
    (0, 0)
}

#[cfg(windows)]
fn native_x64() -> bool {
    if cfg!(target_pointer_width = "64") {
        return true;
    }
    let mut wow64 = 0;
    unsafe {
        winapi::um::wow64apiset::IsWow64Process(
            winapi::um::processthreadsapi::GetCurrentProcess(),
            &mut wow64,
        ) != 0
            && wow64 != 0
    }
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

    #[test]
    fn picks_the_engine_for_each_windows() {
        assert_eq!(pick(10, 0, true, None), Ok(MODERN)); // Windows 10/11 x64
        assert_eq!(pick(10, 0, false, None), Ok(LEGACY)); // Windows 10 x86
        assert_eq!(pick(6, 3, true, None), Ok(LEGACY)); // Windows 8.1 x64
        assert_eq!(pick(6, 1, false, None), Ok(LEGACY)); // Windows 7 x86
        assert_eq!(pick(6, 1, true, None), Ok(LEGACY)); // Windows 7 x64
        assert_eq!(pick(6, 0, true, None), Err(())); // Vista
        assert_eq!(pick(5, 1, false, None), Err(())); // XP x86
        assert_eq!(pick(5, 2, true, None), Err(())); // XP x64
    }

    #[test]
    fn a_forced_engine_never_leaves_the_supported_set() {
        assert_eq!(pick(10, 0, true, Some("x86")), Ok(LEGACY));
        assert_eq!(pick(6, 1, true, Some("x64")), Ok(MODERN));
        assert_eq!(pick(6, 1, false, Some("x64")), Ok(LEGACY));
        assert_eq!(pick(10, 0, true, Some("other")), Ok(MODERN));
        assert_eq!(pick(5, 1, false, Some("x86")), Err(()));
    }

    #[test]
    fn strips_only_the_engine_folder() {
        assert_eq!(strip_variant(".\\x86\\UNITECH-Remote.exe"), "./UNITECH-Remote.exe");
        assert_eq!(strip_variant("./x64/data/app.so"), "./data/app.so");
        assert_eq!(strip_variant("./data/x86/file"), "./data/x86/file");
        assert_eq!(variant_of(".\\X64\\a.dll"), Some(MODERN));
        assert_eq!(variant_of("./data/a.dll"), None);
    }
}
