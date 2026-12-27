//! Startup diagnostics for legacy Windows (XP to 7), where a failure of the launcher or of the
//! engine may otherwise leave no trace on screen. Each step is appended to
//! `UNITECH-Remote-Suporte-diagnostico.txt`, next to the launcher and in the temporary folder.
//! Nothing but the startup steps is recorded (no IDs, passwords or screen content).
use std::{
    io::Write,
    path::PathBuf,
    sync::atomic::{AtomicBool, Ordering},
};

const FILE_NAME: &str = "UNITECH-Remote-Suporte-diagnostico.txt";
const ENV_KEY: &str = "UNITECH_REMOTE_DIAG";

static ENABLED: AtomicBool = AtomicBool::new(false);

pub(crate) fn enable() {
    ENABLED.store(true, Ordering::Relaxed);
}

pub(crate) fn enabled() -> bool {
    ENABLED.load(Ordering::Relaxed) || std::env::var(ENV_KEY).map(|v| v == "1").unwrap_or(false)
}

fn targets() -> Vec<PathBuf> {
    let mut targets = Vec::new();
    if let Some(dir) = std::env::current_exe().ok().and_then(|exe| exe.parent().map(|p| p.to_path_buf())) {
        targets.push(dir.join(FILE_NAME));
    }
    targets.push(std::env::temp_dir().join(FILE_NAME));
    targets
}

/// File the engine appends its own fatal errors to (next to the launcher).
pub(crate) fn engine_report_file() -> Option<PathBuf> {
    if !enabled() {
        return None;
    }
    targets().into_iter().next()
}

pub(crate) fn log(message: &str) {
    if !enabled() {
        return;
    }
    let seconds = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0);
    for target in targets() {
        if let Ok(mut file) = std::fs::OpenOptions::new().create(true).append(true).open(target) {
            let _ = writeln!(file, "[{}] {}", seconds, message);
        }
    }
}

/// Records a panic of the launcher itself.
pub(crate) fn install_panic_hook() {
    let previous = std::panic::take_hook();
    std::panic::set_hook(Box::new(move |info| {
        enable();
        log(&format!("PANIC {}", info));
        previous(info);
    }));
}
