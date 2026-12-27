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

/// Code addresses found on the stack of the failing thread, relative to the program image, to be
/// matched against the linker map of the build. A plain scan (no debug library, nothing loaded):
/// it lists every stack word that points into the program, so it also shows stale entries.
#[cfg(all(windows, not(feature = "flutter")))]
fn fatal_error_stack() -> String {
    #[cfg(target_arch = "x86")]
    {
        #[repr(C)]
        struct MemoryBasicInformation {
            base_address: usize,
            allocation_base: usize,
            allocation_protect: u32,
            region_size: usize,
            state: u32,
            protect: u32,
            kind: u32,
        }
        extern "system" {
            fn GetModuleHandleW(name: *const u16) -> usize;
            fn VirtualQuery(address: usize, info: *mut MemoryBasicInformation, size: usize) -> usize;
            fn GetCurrentThreadId() -> u32;
        }
        let marker = 0usize;
        let mut out = String::new();
        unsafe {
            let image = GetModuleHandleW(std::ptr::null());
            if image == 0 {
                return out;
            }
            // SizeOfImage from the PE optional header.
            let pe = image + *((image + 0x3c) as *const u32) as usize;
            let image_size = *((pe + 0x50) as *const u32) as usize;
            let mut info: MemoryBasicInformation = std::mem::zeroed();
            let start = &marker as *const usize as usize;
            if VirtualQuery(start, &mut info, std::mem::size_of::<MemoryBasicInformation>()) == 0 {
                return out;
            }
            let end = info.base_address + info.region_size;
            out.push_str(&format!("thread id {} pilha (enderecos relativos):", GetCurrentThreadId()));
            let mut address = (start + 3) & !3;
            let mut count = 0;
            while address + 4 <= end && count < 160 {
                let value = *(address as *const usize);
                if value >= image + 0x1000 && value < image + image_size {
                    out.push_str(&format!(" {:x}", value - image));
                    count += 1;
                }
                address += 4;
            }
        }
        out
    }
    #[cfg(not(target_arch = "x86"))]
    {
        String::new()
    }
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
            "ERRO FATAL do motor {} (thread {}): {}\n{}",
            env!("CARGO_PKG_VERSION"),
            thread.name().unwrap_or("?"),
            info,
            fatal_error_stack()
        );
        let line = format!("{}\nPILHA (RVA): {}", line, fatal_error_stack());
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

/// Addresses found on the current stack that point into this program's code, as offsets from
/// its base (resolved afterwards with the linker map kept from the build). Addresses only.
#[cfg(all(windows, target_arch = "x86", not(feature = "flutter")))]
fn fatal_error_stack() -> String {
    extern "system" {
        fn GetModuleHandleW(name: *const u16) -> *const u8;
    }
    let marker = 0usize;
    let mut out = String::new();
    unsafe {
        let base = GetModuleHandleW(std::ptr::null()) as usize;
        if base == 0 {
            return out;
        }
        // SizeOfImage from the PE optional header.
        let pe = base + *((base + 0x3c) as *const u32) as usize;
        let size = *((pe + 0x50) as *const u32) as usize;
        let stack_top: usize;
        std::arch::asm!("mov {}, fs:[4]", out(reg) stack_top, options(nostack, readonly));
        let mut cursor = (&marker as *const usize as usize + 3) & !3;
        let mut found = 0;
        while cursor + 4 <= stack_top && found < 160 {
            let value = *(cursor as *const usize);
            if value > base + 0x1000 && value < base + size {
                out.push_str(&format!("{:x} ", value - base));
                found += 1;
            }
            cursor += 4;
        }
    }
    out
}

#[cfg(all(windows, not(target_arch = "x86"), not(feature = "flutter")))]
fn fatal_error_stack() -> String {
    String::new()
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
    hbb_common::log::info!("main is returning");
    common::global_clean();
    exit_code
}
