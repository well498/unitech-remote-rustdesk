//! Installation on Windows XP / Server 2003.
//!
//! The regular installer hands a batch file to an elevated `cmd.exe` and protects it with
//! OWNER RIGHTS ACEs, the UTF-8 code page, `%PUBLIC%`, `%ProgramData%`, `netsh advfirewall` and
//! `timeout` - none of which exist before Windows Vista. Those systems have no elevation either:
//! a process is privileged exactly when it runs as an administrator. So here the same steps are
//! done in-process, with native calls, and only when the current user already is an administrator.
//! Nothing in this file runs on Windows Vista or later (callers gate on
//! `windows_xp::lacks_pipe_peer_api()`).
use super::*;
use std::{os::windows::process::CommandExt, path::Path, process::Command};

const CREATE_NO_WINDOW: u32 = 0x0800_0000;

fn require_administrator() -> ResultType<()> {
    if crate::platform::windows_xp::is_admin_process(None)? {
        return Ok(());
    }
    bail!("No Windows XP a instalação exige uma conta de administrador. Entre com um usuário administrador e tente novamente");
}

fn system_tool(name: &str) -> ResultType<PathBuf> {
    super::installer_shell::get_system_executable(name)
}

/// Runs a system tool and waits; failures are reported to the log only.
fn run_tool(name: &str, args: &[&str]) -> bool {
    let Ok(tool) = system_tool(name) else {
        log::warn!("XP installer: {name} not found");
        return false;
    };
    match Command::new(&tool)
        .args(args)
        .creation_flags(CREATE_NO_WINDOW)
        .stdin(std::process::Stdio::null())
        .stdout(std::process::Stdio::null())
        .stderr(std::process::Stdio::null())
        .status()
    {
        Ok(status) => {
            log::info!("XP installer: {name} {args:?} -> {status}");
            status.success()
        }
        Err(error) => {
            log::warn!("XP installer: {name} {args:?} failed: {error}");
            false
        }
    }
}

/// Folders shared by all users, e.g. "Common Desktop", "Common Programs", "Common Startup".
fn common_folder(name: &str) -> ResultType<PathBuf> {
    let folders = RegKey::predef(HKEY_LOCAL_MACHINE).open_subkey(
        "SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Shell Folders",
    )?;
    let value: String = folders.get_value(name)?;
    if value.is_empty() {
        bail!("Shell folder {name} is empty");
    }
    Ok(PathBuf::from(value))
}

fn start_menu_folder() -> ResultType<PathBuf> {
    Ok(common_folder("Common Programs")?.join(crate::get_app_name()))
}

fn tray_shortcut() -> ResultType<PathBuf> {
    Ok(common_folder("Common Startup")?.join(format!("{} Tray.lnk", crate::get_app_name())))
}

fn desktop_shortcut() -> ResultType<PathBuf> {
    Ok(common_folder("Common Desktop")?.join(format!("{}.lnk", crate::get_app_name())))
}

fn remove_file_logged(path: ResultType<PathBuf>) {
    match path {
        Ok(path) => match fs::remove_file(&path) {
            Err(error) if error.kind() != io::ErrorKind::NotFound => {
                log::warn!("XP installer: could not remove {}: {error}", path.display())
            }
            _ => {}
        },
        Err(error) => log::warn!("XP installer: {error}"),
    }
}

fn copy_dir(source: &Path, destination: &Path) -> ResultType<()> {
    fs::create_dir_all(destination)?;
    for entry in fs::read_dir(source)? {
        let entry = entry?;
        let metadata = fs::symlink_metadata(entry.path())?;
        if metadata.is_symlink() {
            continue;
        }
        let target = destination.join(entry.file_name());
        if metadata.is_dir() {
            copy_dir(&entry.path(), &target)?;
        } else {
            fs::copy(entry.path(), &target).map_err(|error| {
                anyhow!("Falha ao copiar {}: {error}", target.display())
            })?;
        }
    }
    Ok(())
}

fn hkcr_set(subkey: &str, name: &str, value: &str) -> ResultType<()> {
    let (key, _) = RegKey::predef(HKEY_CLASSES_ROOT).create_subkey(subkey)?;
    key.set_value(name, &value)?;
    Ok(())
}

fn stop_and_delete_service() {
    let app_name = crate::get_app_name();
    run_tool("sc.exe", &["stop", &app_name]);
    run_tool("sc.exe", &["delete", &app_name]);
}

fn kill_other_instances() {
    let app_name = crate::get_app_name();
    let filter = format!("PID ne {}", get_current_pid());
    // taskkill is not shipped with every Windows XP edition; a missing tool is not an error.
    run_tool("taskkill.exe", &["/F", "/IM", WIN_TOPMOST_INJECTED_PROCESS_EXE]);
    run_tool(
        "taskkill.exe",
        &["/F", "/IM", &format!("{app_name}.exe"), "/FI", &filter],
    );
    std::thread::sleep(std::time::Duration::from_millis(500));
}

/// Copies the configuration of the installing user to the LocalSystem profile, the same way the
/// regular installer does it: a short-lived service that runs `--import-config`.
fn import_config(exe: &str) {
    if config::is_outgoing_only() {
        return;
    }
    let app_name = crate::get_app_name();
    let config_path = Config::file();
    let Some(config_path) = config_path.to_str() else {
        return;
    };
    let binary = format!("\"{exe}\" --import-config \"{config_path}\"");
    run_tool(
        "sc.exe",
        &["create", &app_name, "binPath=", &binary, "start=", "demand"],
    );
    run_tool("sc.exe", &["start", &app_name]);
    stop_and_delete_service();
}

fn create_service(exe: &str) -> ResultType<()> {
    if config::is_outgoing_only() || Config::get_option("stop-service") == "Y" {
        return Ok(());
    }
    let app_name = crate::get_app_name();
    let binary = format!("\"{exe}\" --service");
    let display = format!("{app_name} Service");
    if !run_tool(
        "sc.exe",
        &[
            "create",
            &app_name,
            "binPath=",
            &binary,
            "start=",
            "auto",
            "DisplayName=",
            &display,
        ],
    ) {
        bail!("Não foi possível registrar o serviço {app_name}");
    }
    if !run_tool("sc.exe", &["start", &app_name]) {
        log::warn!("XP installer: the service was registered but did not start");
    }
    Ok(())
}

fn write_tray_shortcut(exe: &str, icon: Option<&str>) -> ResultType<()> {
    if config::is_outgoing_only() || Config::get_option("stop-service") == "Y" {
        return Ok(());
    }
    fs::write(tray_shortcut()?, shortcut_bytes(exe, Some("--tray"), icon)?)?;
    Ok(())
}

fn firewall(exe: &str, allow: bool) {
    let name = format!("{} Service", crate::get_app_name());
    let program = format!("program={exe}");
    if allow {
        // Windows XP SP2+ firewall: allow the program itself, no port is opened by number.
        run_tool(
            "netsh.exe",
            &[
                "firewall",
                "add",
                "allowedprogram",
                &program,
                &format!("name={name}"),
                "mode=ENABLE",
            ],
        );
    } else {
        run_tool(
            "netsh.exe",
            &["firewall", "delete", "allowedprogram", &program],
        );
    }
}

/// Starts the installed program a moment after this process is gone.
fn start_installed(exe: &str, with_window: bool) {
    if with_window {
        if let Ok(cmd) = system_tool("cmd.exe") {
            // `timeout` does not exist on Windows XP.
            allow_err!(Command::new(cmd)
                .raw_arg(format!("/c ping -n 3 127.0.0.1 > nul & \"{exe}\""))
                .creation_flags(CREATE_NO_WINDOW)
                .spawn());
        }
    }
    if Config::get_option("stop-service") != "Y" {
        allow_err!(Command::new(exe).arg("--tray").spawn());
    }
    std::thread::sleep(std::time::Duration::from_millis(300));
}

pub(super) fn install_me(options: &str, path: String, silent: bool) -> ResultType<()> {
    require_administrator()?;
    let app_name = crate::get_app_name();
    let (subkey, default_path, _, default_exe) = get_default_install_info();
    let mut path = path.trim_end_matches('\\').to_owned();
    let mut exe = default_exe;
    if path.is_empty() {
        path = default_path;
    } else {
        exe = exe.replace(&default_path, &path);
    }
    for value in [&path, &exe] {
        validate_install_value(value)?;
    }
    let current_exe = std::env::current_exe()?;
    let source_dir = current_exe
        .parent()
        .ok_or_else(|| anyhow!("Current executable has no parent directory"))?
        .to_owned();
    let source_name = current_exe
        .file_name()
        .ok_or_else(|| anyhow!("Current executable has no file name"))?
        .to_owned();
    log::info!(
        "XP installer: {} -> {path} (options: {options})",
        source_dir.display()
    );

    // A previous installation must let go of its files first.
    stop_and_delete_service();
    kill_other_instances();

    if let Some(lic) = get_license() {
        Config::set_option("key".into(), lic.key);
        Config::set_option("custom-rendezvous-server".into(), lic.host);
        Config::set_option("api-server".into(), lic.api);
    }

    let destination = PathBuf::from(&path);
    if !source_dir.eq(&destination) {
        copy_dir(&source_dir, &destination)?;
        let copied = destination.join(&source_name);
        let installed = PathBuf::from(&exe);
        if copied != installed {
            if installed.exists() {
                fs::remove_file(&installed)?;
            }
            fs::rename(&copied, &installed)?;
        }
    }

    let icon = get_custom_icon(&path, &exe);
    let icon = icon.as_deref();
    let size = get_directory_size_kb(&path) as u32;
    let version = crate::VERSION.replace('-', ".");
    let mut numbers = crate::VERSION
        .split('.')
        .map(|part| part.parse::<u32>().unwrap_or(0));
    let (uninstall_key, _) = RegKey::predef(HKEY_LOCAL_MACHINE)
        .create_subkey(subkey.replace("HKEY_LOCAL_MACHINE\\", ""))?;
    uninstall_key.set_value("DisplayIcon", &icon.unwrap_or(exe.as_str()))?;
    uninstall_key.set_value("DisplayName", &app_name)?;
    uninstall_key.set_value("DisplayVersion", &version)?;
    uninstall_key.set_value("Version", &version)?;
    uninstall_key.set_value("BuildDate", &crate::BUILD_DATE)?;
    uninstall_key.set_value("InstallLocation", &path)?;
    uninstall_key.set_value("Publisher", &app_name)?;
    uninstall_key.set_value("VersionMajor", &numbers.next().unwrap_or(0))?;
    uninstall_key.set_value("VersionMinor", &numbers.next().unwrap_or(0))?;
    uninstall_key.set_value("VersionBuild", &numbers.next().unwrap_or(0))?;
    uninstall_key.set_value("UninstallString", &format!("\"{exe}\" --uninstall"))?;
    uninstall_key.set_value("EstimatedSize", &size)?;
    uninstall_key.set_value("WindowsInstaller", &0u32)?;

    let main_shortcut = shortcut_bytes(&exe, None, icon)?;
    let uninstall_shortcut = shortcut_bytes(&exe, Some("--uninstall"), Some("msiexec.exe"))?;
    let uninstall_name = format!("Uninstall {app_name}.lnk");
    fs::write(destination.join(&uninstall_name), &uninstall_shortcut)?;
    let desktop = options.contains("desktopicon");
    if desktop {
        fs::write(desktop_shortcut()?, &main_shortcut)?;
    }
    let start_menu = options.contains("startmenu");
    if start_menu {
        let folder = start_menu_folder()?;
        fs::create_dir_all(&folder)?;
        fs::write(folder.join(format!("{app_name}.lnk")), &main_shortcut)?;
        fs::write(folder.join(&uninstall_name), &uninstall_shortcut)?;
    }
    write_tray_shortcut(&exe, icon)?;

    let ext = app_name.to_lowercase();
    let flag = |on: bool| if on { "1" } else { "0" };
    hkcr_set(&format!(".{ext}"), REG_NAME_INSTALL_DESKTOPSHORTCUTS, flag(desktop))?;
    hkcr_set(&format!(".{ext}"), REG_NAME_INSTALL_STARTMENUSHORTCUTS, flag(start_menu))?;
    hkcr_set(&format!(".{ext}"), REG_NAME_INSTALL_PRINTER, "0")?;
    hkcr_set(&format!(".{ext}"), "FIREWALLRULES", "1")?;
    hkcr_set(&format!(".{ext}\\DefaultIcon"), "", &format!("\"{exe}\",0"))?;
    hkcr_set(
        &format!(".{ext}\\shell\\open\\command"),
        "",
        &format!("\"{exe}\" --play \"%1\""),
    )?;
    hkcr_set(&ext, "URL Protocol", "")?;
    hkcr_set(
        &format!("{ext}\\shell\\open\\command"),
        "",
        &format!("\"{exe}\" \"%1\""),
    )?;

    firewall(&exe, true);
    import_config(&exe);
    create_service(&exe)?;
    log::info!("XP installer: done");
    start_installed(&exe, !silent);
    Ok(())
}

pub(super) fn uninstall_me(kill_self: bool) -> ResultType<()> {
    require_administrator()?;
    let app_name = crate::get_app_name();
    let (subkey, path, _, exe) = get_install_info();
    validate_install_value(&path)?;
    stop_and_delete_service();
    kill_other_instances();
    firewall(&exe, false);
    remove_file_logged(tray_shortcut());
    remove_file_logged(desktop_shortcut());
    if let Ok(folder) = start_menu_folder() {
        fs::remove_dir_all(folder).ok();
    }
    let ext = app_name.to_lowercase();
    let hkcr = RegKey::predef(HKEY_CLASSES_ROOT);
    hkcr.delete_subkey_all(format!(".{ext}")).ok();
    hkcr.delete_subkey_all(&ext).ok();
    RegKey::predef(HKEY_LOCAL_MACHINE)
        .delete_subkey_all(subkey.replace("HKEY_LOCAL_MACHINE\\", ""))
        .ok();
    // The running executable cannot delete its own folder: a detached cmd does it afterwards.
    if Path::new(&path).join(format!("{app_name}.exe")).exists() {
        let cmd = system_tool("cmd.exe")?;
        Command::new(cmd)
            .raw_arg(format!(
                "/c ping -n 3 127.0.0.1 > nul & rd /s /q \"{path}\""
            ))
            .current_dir(std::env::temp_dir())
            .creation_flags(CREATE_NO_WINDOW)
            .spawn()?;
    }
    if kill_self {
        std::process::exit(0);
    }
    Ok(())
}

/// Same contract as `install_service`: `true` means "failed, keep running".
pub(super) fn install_service() -> bool {
    let result = (|| -> ResultType<String> {
        require_administrator()?;
        let (_, path, _, exe) = get_install_info();
        Config::set_option("stop-service".into(), "".into());
        stop_and_delete_service();
        kill_other_instances();
        let icon = get_custom_icon(&path, &exe);
        write_tray_shortcut(&exe, icon.as_deref())?;
        import_config(&exe);
        create_service(&exe)?;
        Ok(exe)
    })();
    match result {
        Ok(exe) => {
            start_installed(&exe, true);
            std::process::exit(0);
        }
        Err(error) => {
            log::error!("XP installer: failed to install the service: {error:#}");
            true
        }
    }
}

/// Same contract as `uninstall_service`: `true` means "failed, keep running".
pub(super) fn uninstall_service(show_new_window: bool) -> bool {
    if let Err(error) = require_administrator() {
        log::error!("XP installer: {error:#}");
        return true;
    }
    let (_, _, _, exe) = get_install_info();
    Config::set_option("stop-service".into(), "Y".into());
    stop_and_delete_service();
    remove_file_logged(tray_shortcut());
    kill_other_instances();
    start_installed(&exe, show_new_window);
    std::process::exit(0);
}
