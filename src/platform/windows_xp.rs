//! Windows XP / Server 2003 fallbacks.
//!
//! Those systems cannot tell which process is on the other end of a named pipe
//! (`GetNamedPipeClientProcessId` and friends arrived with Windows Vista). There the IPC
//! authorization uses the *identity* of the pipe client instead: the server briefly impersonates
//! the client and reads its token (LocalSystem? which session? administrator?). Every path here
//! is gated on the API really being absent, not on a reported Windows version, so compatibility
//! modes on newer Windows never reach it.
use hbb_common::{bail, ResultType};
use std::{ffi::c_void, sync::OnceLock};

type Handle = *mut c_void;

#[link(name = "kernel32")]
extern "system" {
    fn GetModuleHandleA(name: *const u8) -> Handle;
    fn GetProcAddress(module: Handle, name: *const u8) -> *const c_void;
    fn GetCurrentThread() -> Handle;
    fn CloseHandle(handle: Handle) -> i32;
}

#[link(name = "advapi32")]
extern "system" {
    fn ImpersonateNamedPipeClient(pipe: Handle) -> i32;
    fn RevertToSelf() -> i32;
    fn OpenThreadToken(thread: Handle, access: u32, as_self: i32, token: *mut Handle) -> i32;
    fn GetTokenInformation(token: Handle, class: u32, info: *mut c_void, len: u32, ret: *mut u32) -> i32;
    fn IsWellKnownSid(sid: *mut c_void, kind: u32) -> i32;
    fn CreateWellKnownSid(kind: u32, domain: *mut c_void, sid: *mut c_void, len: *mut u32) -> i32;
    fn CheckTokenMembership(token: Handle, sid: *mut c_void, is_member: *mut i32) -> i32;
}

const TOKEN_QUERY: u32 = 0x0008;
const TOKEN_USER: u32 = 1;
const TOKEN_SESSION_ID: u32 = 12;
const WIN_LOCAL_SYSTEM_SID: u32 = 22;
const WIN_BUILTIN_ADMINISTRATORS_SID: u32 = 26;

pub struct PipePeerIdentity {
    pub is_system: bool,
    pub session_id: Option<u32>,
    pub is_admin: bool,
}

/// `true` only on Windows versions without `GetNamedPipeClientProcessId` (XP, Server 2003).
pub fn lacks_pipe_peer_api() -> bool {
    static LACKS: OnceLock<bool> = OnceLock::new();
    *LACKS.get_or_init(|| unsafe {
        let kernel32 = GetModuleHandleA(b"kernel32.dll\0".as_ptr());
        kernel32.is_null() || GetProcAddress(kernel32, b"GetNamedPipeClientProcessId\0".as_ptr()).is_null()
    })
}

/// Identity of the client connected to `pipe` (server side).
pub fn pipe_client_identity(pipe: Handle) -> ResultType<PipePeerIdentity> {
    unsafe {
        if ImpersonateNamedPipeClient(pipe) == 0 {
            bail!("Failed to impersonate IPC client: {}", std::io::Error::last_os_error());
        }
        let mut token: Handle = std::ptr::null_mut();
        let opened = OpenThreadToken(GetCurrentThread(), TOKEN_QUERY, 1, &mut token);
        let open_error = std::io::Error::last_os_error();
        if RevertToSelf() == 0 {
            // Never keep running with someone else's identity.
            std::process::abort();
        }
        if opened == 0 {
            bail!("Failed to read IPC client token: {}", open_error);
        }
        let identity = read_identity(token);
        CloseHandle(token);
        identity
    }
}

unsafe fn read_identity(token: Handle) -> ResultType<PipePeerIdentity> {
    // TOKEN_USER followed by the SID it points to.
    let mut user = [0u64; 16];
    let mut len = 0u32;
    if GetTokenInformation(
        token,
        TOKEN_USER,
        user.as_mut_ptr() as _,
        std::mem::size_of_val(&user) as u32,
        &mut len,
    ) == 0
    {
        bail!("Failed to read IPC client user: {}", std::io::Error::last_os_error());
    }
    let sid = *(user.as_ptr() as *const *mut c_void);
    let is_system = IsWellKnownSid(sid, WIN_LOCAL_SYSTEM_SID) != 0;

    let mut session = 0u32;
    let session_id = (GetTokenInformation(
        token,
        TOKEN_SESSION_ID,
        &mut session as *mut u32 as _,
        std::mem::size_of::<u32>() as u32,
        &mut len,
    ) != 0)
        .then_some(session);

    let mut admins = [0u64; 16];
    let mut admins_len = std::mem::size_of_val(&admins) as u32;
    let mut member = 0i32;
    let is_admin = CreateWellKnownSid(
        WIN_BUILTIN_ADMINISTRATORS_SID,
        std::ptr::null_mut(),
        admins.as_mut_ptr() as _,
        &mut admins_len,
    ) != 0
        && CheckTokenMembership(token, admins.as_mut_ptr() as _, &mut member) != 0
        && member != 0;

    Ok(PipePeerIdentity {
        is_system,
        session_id,
        is_admin,
    })
}
