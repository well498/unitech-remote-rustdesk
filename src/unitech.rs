//! UNITECH Remote: built-in defaults applied through RustDesk's own custom-client settings maps
//! (the same ones `custom.txt` fills). No connection, protocol or cryptography code is changed.
//!
//! Build-time variables (all optional, see unitech/docs/SERVIDOR-PADRAO.md):
//! - `UNITECH_ID_SERVER`    default ID/rendezvous server, e.g. `192.168.0.50` or `remoto.example.com`
//! - `UNITECH_RELAY_SERVER` default relay server (usually unnecessary: hbbs announces its relay)
//! - `UNITECH_RS_PUB_KEY`   public key of the server (`id_ed25519.pub`)
//!
//! The server values are locked (RustDesk's `OVERWRITE_SETTINGS`): Settings > Network is hidden,
//! and user configuration, `--option`, `--config` and the executable name cannot redirect the
//! client. An administrator can point a computer to another UNITECH server through the machine
//! policy `HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote` (`IdServer`, `Key`, optional
//! `RelayServer`), which only administrators can write. See unitech/docs/SERVIDOR-PADRAO.md.
use hbb_common::config;
use std::collections::HashMap;

pub const UNITECH_VERSION: &str = "0.1.5-alpha";
/// Commercial product name shown to people. Internal identifiers (`APP_NAME` = `UNITECH-Remote`:
/// service, folders, registry, executable, MSI upgrade code) stay unchanged for compatibility.
pub const PRODUCT_NAME: &str = "UNITECH Remote Suporte";
pub const UNITECH_SOURCE_URL: &str = "https://github.com/well498/unitech-remote-rustdesk";

pub fn apply_builtin_config() {
    static ONCE: std::sync::Once = std::sync::Once::new();
    ONCE.call_once(|| {
        fill(&config::OVERWRITE_SETTINGS, &server_settings());
        fill(&config::OVERWRITE_SETTINGS, &admin_policy_proxy());
        fill(&config::OVERWRITE_SETTINGS, &overwrite_settings());
        fill(&config::DEFAULT_LOCAL_SETTINGS, &default_local_settings());
        fill(&config::BUILTIN_SETTINGS, &builtin_settings());
        fill(&config::HARD_SETTINGS, &hard_settings());
    });
}

fn fill(map: &std::sync::RwLock<HashMap<String, String>>, values: &[(&str, String)]) {
    let mut map = map.write().unwrap();
    for (k, v) in values {
        map.entry((*k).to_owned()).or_insert_with(|| v.clone());
    }
}

struct ServerConfig {
    id_server: String,
    relay_server: String,
    key: String,
}

fn builtin_server() -> Option<ServerConfig> {
    let id_server = option_env!("UNITECH_ID_SERVER")
        .unwrap_or_default()
        .trim()
        .to_owned();
    if id_server.is_empty() {
        return None;
    }
    Some(ServerConfig {
        id_server,
        relay_server: option_env!("UNITECH_RELAY_SERVER")
            .unwrap_or_default()
            .trim()
            .to_owned(),
        key: option_env!("UNITECH_RS_PUB_KEY")
            .unwrap_or_default()
            .trim()
            .to_owned(),
    })
}

#[cfg(windows)]
fn admin_policy_server() -> Option<ServerConfig> {
    use winreg::{enums::HKEY_LOCAL_MACHINE, RegKey};
    let key = RegKey::predef(HKEY_LOCAL_MACHINE)
        .open_subkey("SOFTWARE\\Policies\\UNITECH BRASIL\\UNITECH Remote")
        .ok()?;
    let get = |name: &str| -> String {
        key.get_value::<String, _>(name)
            .unwrap_or_default()
            .trim()
            .to_owned()
    };
    let policy = ServerConfig {
        id_server: get("IdServer"),
        relay_server: get("RelayServer"),
        key: get("Key"),
    };
    if policy.id_server.is_empty() {
        return None;
    }
    if !is_authorized_server(&policy.id_server, &policy.key)
        || (!policy.relay_server.is_empty() && is_public_rustdesk_host(&policy.relay_server))
    {
        hbb_common::log::error!(
            "UNITECH: ignoring the server policy (public server or missing key)"
        );
        return None;
    }
    Some(policy)
}

#[cfg(not(windows))]
fn admin_policy_server() -> Option<ServerConfig> {
    None
}

/// Corporate proxy (e.g. hospital networks) set by an administrator in the same policy key:
/// `ProxyUrl` (`socks5://host:port` or `http://host:port`), optional `ProxyUsername`/`ProxyPassword`.
/// Uses RustDesk's own overwrite proxy settings; nothing is built into the executable.
#[cfg(windows)]
fn admin_policy_proxy() -> Vec<(&'static str, String)> {
    use winreg::{enums::HKEY_LOCAL_MACHINE, RegKey};
    let Ok(key) = RegKey::predef(HKEY_LOCAL_MACHINE)
        .open_subkey("SOFTWARE\\Policies\\UNITECH BRASIL\\UNITECH Remote")
    else {
        return Vec::new();
    };
    let get = |name: &str| -> String {
        key.get_value::<String, _>(name)
            .unwrap_or_default()
            .trim()
            .to_owned()
    };
    let url = get("ProxyUrl");
    if url.is_empty() {
        return Vec::new();
    }
    vec![
        ("proxy-url", url),
        ("proxy-username", get("ProxyUsername")),
        ("proxy-password", get("ProxyPassword")),
    ]
}

#[cfg(not(windows))]
fn admin_policy_proxy() -> Vec<(&'static str, String)> {
    Vec::new()
}

fn server_settings() -> Vec<(&'static str, String)> {
    let Some(server) = admin_policy_server().or_else(builtin_server) else {
        return Vec::new();
    };
    vec![
        ("custom-rendezvous-server", server.id_server),
        ("relay-server", server.relay_server),
        ("key", server.key),
    ]
}

/// Whether the server values are locked (a UNITECH server is built in or set by policy).
pub fn server_locked() -> bool {
    config::OVERWRITE_SETTINGS
        .read()
        .map(|m| {
            m.get("custom-rendezvous-server")
                .map_or(false, |v| !v.is_empty())
        })
        .unwrap_or(false)
}

fn is_public_rustdesk_host(host: &str) -> bool {
    let h = host.trim().to_ascii_lowercase();
    let h = h
        .split(':')
        .next()
        .unwrap_or_default()
        .trim_end_matches('.');
    h == "rustdesk.com" || h.ends_with(".rustdesk.com")
}

/// A server an administrator may configure: not RustDesk's public infrastructure, and with the
/// server's public key (without it the client would accept any server at that address).
fn is_authorized_server(host: &str, key: &str) -> bool {
    !host.trim().is_empty() && !key.trim().is_empty() && !is_public_rustdesk_host(host)
}

fn overwrite_settings() -> Vec<(&'static str, String)> {
    // The stock updater downloads RustDesk builds from github.com/rustdesk.
    #[allow(unused_mut)]
    let mut v = vec![("allow-auto-update", "N".to_owned())];
    // Android: every session must be accepted on the device (no password-only access), so the
    // person holding the phone always gives explicit consent before anyone sees the screen.
    #[cfg(target_os = "android")]
    v.push(("approve-mode", "click".to_owned()));
    v
}

fn default_local_settings() -> Vec<(&'static str, String)> {
    vec![
        ("lang", "pt-br".to_owned()),
        ("disable-discovery-panel", "Y".to_owned()),
        ("disable-group-panel", "Y".to_owned()),
    ]
}

fn builtin_settings() -> Vec<(&'static str, String)> {
    let y = || "Y".to_owned();
    vec![
        // No web API (login, address book, device registration): OSS hbbs has none, and the
        // stock fallback would be admin.rustdesk.com.
        ("register-device", "N".to_owned()),
        // Server, relay, API and key are not shown or editable by ordinary users (see module doc).
        ("hide-network-settings", y()),
        ("hide-server-settings", y()),
        ("hide-proxy-settings", y()),
        ("hide-websocket-settings", y()),
        ("hide-remote-printer-settings", y()),
        ("hide-toolbar-view-camera", y()),
        ("hide-toolbar-terminal", y()),
        ("hide-toolbar-tcp-tunneling", y()),
    ]
}

fn hard_settings() -> Vec<(&'static str, String)> {
    vec![
        ("disable-ab", "Y".to_owned()),
        ("disable-account", "Y".to_owned()),
    ]
}

/// Windows service recovery (the stock install creates the service without failure actions):
/// restart after 5 s, 10 s and 60 s, counter reset daily, also when the service stops with an
/// error. Runs inside the service (LocalSystem), so it covers both MSI and EXE installs.
#[cfg(windows)]
pub fn ensure_service_recovery() {
    use std::os::windows::process::CommandExt;
    const CREATE_NO_WINDOW: u32 = 0x0800_0000;
    let name = crate::get_app_name();
    for args in [
        vec![
            "failure".to_owned(),
            name.clone(),
            "reset=".to_owned(),
            "86400".to_owned(),
            "actions=".to_owned(),
            "restart/5000/restart/10000/restart/60000".to_owned(),
        ],
        vec!["failureflag".to_owned(), name.clone(), "1".to_owned()],
    ] {
        match std::process::Command::new("sc.exe")
            .args(&args)
            .creation_flags(CREATE_NO_WINDOW)
            .output()
        {
            Ok(o) if o.status.success() => {}
            Ok(o) => hbb_common::log::warn!("UNITECH: sc {} failed: {:?}", args[0], o.status),
            Err(e) => hbb_common::log::warn!("UNITECH: sc {} failed: {}", args[0], e),
        }
    }
}

#[cfg(test)]
mod tests {
    // These tests check the values this module produces without calling
    // `apply_builtin_config()`: filling the process-wide settings maps here would race with
    // other tests that compare `Config::get_options()` against the stored config.
    use super::*;

    fn has(v: &[(&str, String)], k: &str, val: &str) -> bool {
        v.iter().any(|(key, value)| *key == k && value == val)
    }

    #[test]
    fn defaults_never_point_to_rustdesk_public_infrastructure() {
        assert!(!config::RENDEZVOUS_SERVERS[0].contains("rustdesk.com"));
        assert_ne!(
            config::RS_PUB_KEY,
            "OeVuKk5nlHiXp+APNn0Y3pC1Iwpwn44JGqrQCsWqmBw="
        );
        assert!(has(&builtin_settings(), "register-device", "N"));
        assert!(has(&overwrite_settings(), "allow-auto-update", "N"));
        assert!(has(&hard_settings(), "disable-account", "Y"));
        assert!(server_settings()
            .iter()
            .all(|(_, v)| !is_public_rustdesk_host(v)));
    }

    #[test]
    fn builtin_server_is_locked_against_user_settings() {
        let Some(server) = builtin_server() else {
            return; // build without a UNITECH server: nothing is locked
        };
        // These entries go to OVERWRITE_SETTINGS, which RustDesk never lets user config replace.
        let v = server_settings();
        assert!(has(&v, "custom-rendezvous-server", &server.id_server));
        assert!(has(&v, "key", &server.key));
        assert!(v.iter().any(|(k, _)| *k == "relay-server"));
    }

    #[test]
    fn server_settings_are_hidden_from_users() {
        let b = builtin_settings();
        for k in [
            "hide-network-settings",
            "hide-server-settings",
            "hide-proxy-settings",
        ] {
            assert!(has(&b, k, "Y"), "{k}");
        }
        for k in ["hide-security-settings", "hide-general-settings"] {
            assert!(!has(&b, k, "Y"), "{k}");
        }
    }

    #[test]
    fn public_or_keyless_servers_are_refused() {
        assert!(!is_authorized_server("rs-ny.rustdesk.com", "abc"));
        assert!(!is_authorized_server("RustDesk.com:21116", "abc"));
        assert!(!is_authorized_server("remote.unitechbrasil.com.br", ""));
        assert!(is_authorized_server("remote.unitechbrasil.com.br", "abc"));
        assert!(!is_public_rustdesk_host("notrustdesk.com"));
    }
}
