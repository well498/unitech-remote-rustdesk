//! UNITECH Remote: Windows capture environment, logged when the capture stream is opened for a
//! voice call and when the microphone delivers only digital silence.
//!
//! It reports the device the audio service *actually opened* (name recorded by the service after
//! its own lookup and fallback), resolves it to a Windows endpoint and queries that endpoint:
//! id, state, mute and volume. The Windows default device is reported separately. When the opened
//! device cannot be resolved to exactly one endpoint the line says so and draws no conclusion.
//! Read-only: nothing is changed.
use hbb_common::{config::Config, log};
use windows::Win32::Media::Audio::IMMDeviceEnumerator;

/// Logs the environment from a separate thread (COM and registry calls must not block async code).
pub fn log_capture_environment(when: &'static str) {
    std::thread::spawn(move || {
        log::info!("[audio-env] {}: {}", when, describe());
    });
}

const MMDEVICES: &str = "SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\MMDevices\\Audio";
const PKEY_DEVICE_DESC: &str = "{a45c254e-df1c-4efd-8020-67d146a850e0},2";
const PKEY_INTERFACE_NAME: &str = "{b3f8fa53-0004-438e-9003-51a46e139bfc},6";

struct Endpoint {
    id: String,
    state: String,
    muted: Option<bool>,
    volume: Option<f32>,
}

fn describe() -> String {
    let account = format!(
        "conta={} usuario={} sessao={}",
        if crate::platform::is_root() {
            "SYSTEM(servico)"
        } else {
            "usuario"
        },
        std::env::var("USERNAME").unwrap_or_default(),
        crate::platform::get_current_process_session_id()
            .map(|s| s.to_string())
            .unwrap_or_else(|| "?".to_owned())
    );
    let selection = format!(
        "selecao_chamada='{}' selecao_configurada='{}'",
        crate::audio_service::get_voice_call_input_device()
            .unwrap_or_else(|| "(nenhuma)".to_owned()),
        Config::get_option("audio-input")
    );
    let com = unsafe { com_query() };
    format!(
        "{} {} {} privacidade_da_conta_que_capta={}",
        account,
        selection,
        com,
        privacy()
    )
}

unsafe fn com_query() -> String {
    use windows::Win32::System::Com::{CoInitializeEx, CoUninitialize, COINIT_MULTITHREADED};
    let init = CoInitializeEx(None, COINIT_MULTITHREADED);
    let r = (|| -> windows::core::Result<String> { unsafe {
        use windows::Win32::{
            Media::Audio::{eCapture, eConsole, MMDeviceEnumerator},
            System::Com::{CoCreateInstance, CLSCTX_ALL},
        };
        let en: IMMDeviceEnumerator = CoCreateInstance(&MMDeviceEnumerator, None, CLSCTX_ALL)?;
        let opened = match crate::unitech_audio_diag::opened_capture_device() {
            None => {
                "dispositivo_real=DESCONHECIDO (captura ainda nao aberta; diagnostico inconclusivo)"
                    .to_owned()
            }
            Some((name, loopback)) => {
                let flow = if loopback { "Render" } else { "Capture" };
                let kind = if loopback {
                    "loopback_saida(SOM DO SISTEMA, nao e microfone)"
                } else {
                    "microfone"
                };
                let ids = endpoint_ids_by_name(flow, &name);
                match ids.len() {
                    1 => match endpoint(&en, &ids[0]) {
                        Ok(e) => format!("dispositivo_real='{}' tipo={} {}", name, kind, show(&e)),
                        Err(err) => format!(
                            "dispositivo_real='{}' tipo={} id={} consulta_falhou=({}) diagnostico inconclusivo",
                            name, kind, ids[0], err
                        ),
                    },
                    0 => format!(
                        "dispositivo_real='{}' tipo={} NAO ENCONTRADO entre os dispositivos ativos (diagnostico inconclusivo)",
                        name, kind
                    ),
                    n => format!(
                        "dispositivo_real='{}' tipo={} AMBIGUO ({} dispositivos com o mesmo nome: {}) diagnostico inconclusivo",
                        name,
                        kind,
                        n,
                        ids.join(",")
                    ),
                }
            }
        };
        let default = match en.GetDefaultAudioEndpoint(eCapture, eConsole) {
            Ok(dev) => {
                let id = device_id(&dev).unwrap_or_default();
                let name = endpoint_name("Capture", &id).unwrap_or_else(|| "?".to_owned());
                match endpoint(&en, &id) {
                    Ok(e) => format!("padrao_windows='{}' {}", name, show(&e)),
                    Err(err) => format!(
                        "padrao_windows='{}' id={} consulta_falhou=({})",
                        name, id, err
                    ),
                }
            }
            Err(e) => format!("padrao_windows=nenhum ({})", e),
        };
        Ok(format!("{} | {}", opened, default))
    }})();
    if init.is_ok() {
        CoUninitialize();
    }
    r.unwrap_or_else(|e| {
        format!(
            "consulta_de_dispositivos_falhou=({}) diagnostico inconclusivo",
            e
        )
    })
}

fn show(e: &Endpoint) -> String {
    format!(
        "id={} estado={} mudo_no_windows={} volume={}",
        e.id,
        e.state,
        match e.muted {
            Some(true) => "SIM",
            Some(false) => "nao",
            None => "?",
        },
        e.volume
            .map(|v| format!("{:.0}%", v * 100.0))
            .unwrap_or_else(|| "?".to_owned())
    )
}

unsafe fn endpoint(en: &IMMDeviceEnumerator, id: &str) -> windows::core::Result<Endpoint> {
    use windows::Win32::{
        Media::Audio::Endpoints::IAudioEndpointVolume, System::Com::CLSCTX_ALL,
    };
    let wide: Vec<u16> = id.encode_utf16().chain(std::iter::once(0)).collect();
    let dev = en.GetDevice(windows::core::PCWSTR(wide.as_ptr()))?;
    let state = match dev.GetState().map(|s| s.0) {
        Ok(1) => "ATIVO".to_owned(),
        Ok(2) => "DESATIVADO".to_owned(),
        Ok(4) => "AUSENTE".to_owned(),
        Ok(8) => "DESCONECTADO".to_owned(),
        Ok(x) => format!("{}", x),
        Err(e) => format!("? ({})", e),
    };
    let vol: windows::core::Result<IAudioEndpointVolume> = dev.Activate(CLSCTX_ALL, None);
    let (muted, volume) = match vol {
        Ok(v) => (
            v.GetMute().ok().map(|m| m.as_bool()),
            v.GetMasterVolumeLevelScalar().ok(),
        ),
        Err(_) => (None, None),
    };
    Ok(Endpoint {
        id: id.to_owned(),
        state,
        muted,
        volume,
    })
}

unsafe fn device_id(dev: &windows::Win32::Media::Audio::IMMDevice) -> Option<String> {
    let p = dev.GetId().ok()?;
    let s = p.to_string().ok();
    windows::Win32::System::Com::CoTaskMemFree(Some(p.0 as *const core::ffi::c_void));
    s
}

/// Friendly name as Windows builds it ("Description (Interface)"), which is what cpal reports.
fn friendly_name(props: &winreg::RegKey) -> Option<String> {
    let desc: String = props.get_value(PKEY_DEVICE_DESC).ok()?;
    match props.get_value::<String, _>(PKEY_INTERFACE_NAME) {
        Ok(iface) if !iface.is_empty() => Some(format!("{} ({})", desc, iface)),
        _ => Some(desc),
    }
}

fn flow_prefix(flow: &str) -> &'static str {
    if flow == "Render" {
        "{0.0.0.00000000}."
    } else {
        "{0.0.1.00000000}."
    }
}

/// Endpoint ids of the *active* devices of `flow` whose friendly name is exactly `name`.
fn endpoint_ids_by_name(flow: &str, name: &str) -> Vec<String> {
    use winreg::{enums::*, RegKey};
    let mut ids = Vec::new();
    let root = match RegKey::predef(HKEY_LOCAL_MACHINE)
        .open_subkey(format!("{}\\{}", MMDEVICES, flow))
    {
        Ok(k) => k,
        Err(_) => return ids,
    };
    for guid in root.enum_keys().flatten() {
        let dev = match root.open_subkey(&guid) {
            Ok(d) => d,
            Err(_) => continue,
        };
        if dev.get_value::<u32, _>("DeviceState").unwrap_or(0) != 1 {
            continue;
        }
        let matches = dev
            .open_subkey("Properties")
            .ok()
            .and_then(|p| friendly_name(&p))
            .map_or(false, |n| n == name);
        if matches {
            ids.push(format!("{}{}", flow_prefix(flow), guid));
        }
    }
    ids
}

fn endpoint_name(flow: &str, id: &str) -> Option<String> {
    use winreg::{enums::*, RegKey};
    let guid = id.rsplit('.').next()?;
    RegKey::predef(HKEY_LOCAL_MACHINE)
        .open_subkey(format!("{}\\{}\\{}\\Properties", MMDEVICES, flow, guid))
        .ok()
        .and_then(|p| friendly_name(&p))
}

/// Microphone privacy switches seen by the account that captures: device-wide (HKLM), the
/// account's "Microphone access" and "Let desktop apps access your microphone" (HKCU, which is
/// SYSTEM's own hive for the installed service).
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
        "maquina={},conta={},apps_desktop={}",
        read(&RegKey::predef(HKEY_LOCAL_MACHINE), KEY),
        read(&RegKey::predef(HKEY_CURRENT_USER), KEY),
        read(&RegKey::predef(HKEY_CURRENT_USER), &format!("{}\\NonPackaged", KEY))
    )
}
