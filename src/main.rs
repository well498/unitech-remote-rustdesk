#![cfg_attr(
    all(not(debug_assertions), target_os = "windows"),
    windows_subsystem = "windows"
)]

use librustdesk::*;

#[cfg(any(target_os = "android", target_os = "ios", feature = "flutter"))]
fn main() {
    if !common::global_init() {
        eprintln!("Global initialization failed.");
        return;
    }
    common::test_rendezvous_server();
    common::test_nat_type();
    common::global_clean();
}

/// Records a fatal error (message and source location only) where it can be found afterwards:
/// in the temporary folder and, when started by the single launcher on legacy Windows, in the
/// launcher's diagnostic file. Without this a release build ends with no trace at all.
#[cfg(all(windows, not(feature = "flutter")))]
fn install_fatal_error_report() {
    let previous = std::panic::take_hook();
    std::panic::set_hook(Box::new(move |info| {
        use std::io::Write;
        let thread = std::thread::current();
        let line = format!(
            "ERRO FATAL do motor {} (thread {}): {}",
            env!("CARGO_PKG_VERSION"),
            thread.name().unwrap_or("?"),
            info
        );
        let mut targets = vec![std::env::temp_dir().join("UNITECH-Remote-motor-falha.txt")];
        if let Some(file) = std::env::var_os("UNITECH_REMOTE_DIAG_FILE") {
            targets.push(file.into());
        }
        for target in targets {
            if let Ok(mut file) = std::fs::OpenOptions::new().create(true).append(true).open(target) {
                let _ = writeln!(file, "{}", line);
            }
        }
        previous(info);
    }));
}

#[cfg(not(any(target_os = "android", target_os = "ios", feature = "flutter")))]
fn main() -> std::process::ExitCode {
    #[cfg(windows)]
    install_fatal_error_report();
    #[cfg(windows)]
    if let Some(exit_code) = platform::handle_service_control() {
        return exit_code;
    }
    #[cfg(all(windows, not(feature = "inline")))]
    unsafe {
        winapi::um::shellscalingapi::SetProcessDpiAwareness(2);
    }
    // Preserve command failures, notably verified macOS offline update failures,
    // as a non-zero process exit status for CLI callers.
    let exit_code = match crate::core_main::core_main() {
        Some(crate::core_main::CoreMainAction::StartUi(mut args)) => {
            ui::start(&mut args);
            std::process::ExitCode::SUCCESS
        }
        Some(crate::core_main::CoreMainAction::ExitFailure(err)) => {
            eprintln!("Command failed: {err}");
            hbb_common::log::error!("Command failed: {err}");
            std::process::ExitCode::FAILURE
        }
        None => std::process::ExitCode::SUCCESS,
    };
    common::global_clean();
    exit_code
}
