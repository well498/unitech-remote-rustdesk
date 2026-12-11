//! UNITECH Remote: built-in defaults applied through RustDesk's own custom-client settings maps
//! (the same ones `custom.txt` fills). No connection, protocol or cryptography code is changed.
//!
//! Build-time variables (all optional, see unitech/docs/SERVIDOR-PADRAO.md):
//! - `UNITECH_ID_SERVER`    default ID/rendezvous server, e.g. `192.168.0.50` or `remoto.example.com`
//! - `UNITECH_RELAY_SERVER` default relay server (usually unnecessary: hbbs announces its relay)
//! - `UNITECH_RS_PUB_KEY`   public key of the server (`id_ed25519.pub`)
//!
//! Every server value is only a *default*: it can still be changed in Settings > Network,
//! by `--config`, or by the executable name (`...-host=SERVER,key=KEY.exe`).
use hbb_common::config;
use std::collections::HashMap;

pub const UNITECH_VERSION: &str = "0.1.0-alpha";
pub const UNITECH_SOURCE_URL: &str = "https://github.com/well498/unitech-remote-rustdesk";

pub fn apply_builtin_config() {
    static ONCE: std::sync::Once = std::sync::Once::new();
    ONCE.call_once(|| {
        fill(&config::DEFAULT_SETTINGS, &default_settings());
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

fn default_settings() -> Vec<(&'static str, String)> {
    let mut v = Vec::new();
    if let Some(s) = option_env!("UNITECH_ID_SERVER").filter(|s| !s.is_empty()) {
        v.push(("custom-rendezvous-server", s.to_owned()));
    }
    if let Some(s) = option_env!("UNITECH_RELAY_SERVER").filter(|s| !s.is_empty()) {
        v.push(("relay-server", s.to_owned()));
    }
    if let Some(s) = option_env!("UNITECH_RS_PUB_KEY").filter(|s| !s.is_empty()) {
        v.push(("key", s.to_owned()));
    }
    v
}

fn overwrite_settings() -> Vec<(&'static str, String)> {
    // The stock updater downloads RustDesk builds from github.com/rustdesk.
    vec![("allow-auto-update", "N".to_owned())]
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
        ("hide-websocket-settings", y()),
        ("hide-remote-printer-settings", y()),
        ("hide-toolbar-view-camera", y()),
        ("hide-toolbar-terminal", y()),
        ("hide-toolbar-tcp-tunneling", y()),
    ]
}

fn hard_settings() -> Vec<(&'static str, String)> {
    vec![("disable-ab", "Y".to_owned()), ("disable-account", "Y".to_owned())]
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn defaults_never_point_to_rustdesk_public_infrastructure() {
        apply_builtin_config();
        assert!(!config::RENDEZVOUS_SERVERS[0].contains("rustdesk.com"));
        assert_ne!(config::RS_PUB_KEY, "OeVuKk5nlHiXp+APNn0Y3pC1Iwpwn44JGqrQCsWqmBw=");
        assert!(config::Config::no_register_device());
        assert_eq!(crate::common::get_api_server(String::new(), String::new()), "");
        assert!(!config::Config::get_bool_option("allow-auto-update"));
        assert!(!config::Config::get_rendezvous_server().contains("rustdesk.com"));
        assert_eq!(crate::get_app_name(), "UNITECH-Remote");
        assert!(crate::common::is_custom_client());
    }

    #[test]
    fn user_settings_still_override_server_defaults() {
        apply_builtin_config();
        // Only defaults: Settings > Network still writes the user's own values above them.
        let overwrite = config::OVERWRITE_SETTINGS.read().unwrap();
        for k in ["custom-rendezvous-server", "relay-server", "key"] {
            assert!(overwrite.get(k).is_none());
        }
    }
}
