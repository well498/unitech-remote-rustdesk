//! UNITECH Remote: Windows capture environment, logged when a voice call starts and when the
//! microphone delivers only digital silence, so a physical test shows *why* a side is silent:
//! which account captures (installed service = SYSTEM, portable = user), which device is the
//! default and which one the call uses, whether Windows has that device muted, and the microphone
//! privacy switches. Read-only: nothing is changed.
use hbb_common::{config::Config, log};

/// Logs the environment from a separate thread (COM and registry calls must not block async code).
pub fn log_capture_environment(when: &'static str) {
    std::thread::spawn(move || {
        log::info!("[audio-env] {}: {}", when, describe());
    });
}

fn describe() -> String {
    let account = if crate::platform::is_root() {
        "SYSTEM (servico instalado)"
    } else {
        "usuario"
    };
    let default = crate::get_default_sound_input().unwrap_or_else(|| "(nenhum)".to_owned());
    let call = crate::audio_service::get_voice_call_input_device()
        .unwrap_or_else(|| "(padrao)".to_owned());
    let configured = Config::get_option("audio-input");
    let endpoint = match default_capture_endpoint() {
        Ok((muted, volume)) => format!(
            "mudo_no_windows={} volume={:.0}%",
            if muted { "SIM" } else { "nao" },
            volume * 100.0
        ),
        Err(e) => format!("mudo_no_windows=? ({})", e),
    };
    format!(
        "conta={} entrada_padrao='{}' entrada_da_chamada='{}' entrada_configurada='{}' {} privacidade={}",
        account,
        default,
        call,
        configured,
        endpoint,
        privacy()
    )
}

fn default_capture_endpoint() -> windows::core::Result<(bool, f32)> {
    use windows::Win32::{
        Media::Audio::{
            eCapture, eConsole, Endpoints::IAudioEndpointVolume, IMMDeviceEnumerator,
            MMDeviceEnumerator,
        },
        System::Com::{
            CoCreateInstance, CoInitializeEx, CoUninitialize, CLSCTX_ALL, COINIT_MULTITHREADED,
        },
    };
    unsafe {
        let init = CoInitializeEx(None, COINIT_MULTITHREADED);
        let r = (|| -> windows::core::Result<(bool, f32)> {
            let en: IMMDeviceEnumerator = CoCreateInstance(&MMDeviceEnumerator, None, CLSCTX_ALL)?;
            let dev = en.GetDefaultAudioEndpoint(eCapture, eConsole)?;
            let vol: IAudioEndpointVolume = dev.Activate(CLSCTX_ALL, None)?;
            Ok((vol.GetMute()?.as_bool(), vol.GetMasterVolumeLevelScalar()?))
        })();
        if init.is_ok() {
            CoUninitialize();
        }
        r
    }
}

/// Microphone privacy switches: device-wide (HKLM), this account's "Microphone access" and
/// "Let desktop apps access your microphone" (HKCU, which is SYSTEM's own hive for the service).
fn privacy() -> String {
    use winreg::{enums::*, RegKey};
    const KEY: &str =
        "SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\CapabilityAccessManager\\ConsentStore\\microphone";
    let read = |root: &RegKey, path: &str| -> String {
        root.open_subkey(path)
            .and_then(|k| k.get_value::<String, _>("Value"))
            .unwrap_or_else(|_| "-".to_owned())
    };
    format!(
        "maquina={} conta={} apps_desktop={}",
        read(&RegKey::predef(HKEY_LOCAL_MACHINE), KEY),
        read(&RegKey::predef(HKEY_CURRENT_USER), KEY),
        read(&RegKey::predef(HKEY_CURRENT_USER), &format!("{}\\NonPackaged", KEY))
    )
}
