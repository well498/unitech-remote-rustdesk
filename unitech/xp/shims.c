/* UNITECH Remote Suporte - Windows XP build only.
 * Import shims for the few Windows APIs the engine links to that Windows XP lacks and YY-Thunks
 * does not cover. Each one calls the real function when the running Windows has it; otherwise it
 * fails cleanly (the callers then use their Windows XP fallback) or uses the XP equivalent. */
#include <windows.h>
#include <winternl.h>

static FARPROC find(const char *dll, const char *name) {
    HMODULE m = GetModuleHandleA(dll);
    if (!m) m = LoadLibraryA(dll);
    return m ? GetProcAddress(m, name) : NULL;
}

BOOL WINAPI unitech_GetNamedPipeClientProcessId(HANDLE pipe, PULONG id) {
    typedef BOOL(WINAPI *F)(HANDLE, PULONG);
    F f = (F)find("kernel32.dll", "GetNamedPipeClientProcessId");
    if (f) return f(pipe, id);
    SetLastError(ERROR_CALL_NOT_IMPLEMENTED);
    return FALSE;
}

BOOL WINAPI unitech_GetNamedPipeServerProcessId(HANDLE pipe, PULONG id) {
    typedef BOOL(WINAPI *F)(HANDLE, PULONG);
    F f = (F)find("kernel32.dll", "GetNamedPipeServerProcessId");
    if (f) return f(pipe, id);
    SetLastError(ERROR_CALL_NOT_IMPLEMENTED);
    return FALSE;
}

BOOL WINAPI unitech_GetNamedPipeServerSessionId(HANDLE pipe, PULONG id) {
    typedef BOOL(WINAPI *F)(HANDLE, PULONG);
    F f = (F)find("kernel32.dll", "GetNamedPipeServerSessionId");
    if (f) return f(pipe, id);
    SetLastError(ERROR_CALL_NOT_IMPLEMENTED);
    return FALSE;
}

BOOL WINAPI unitech_GetVolumeInformationByHandleW(HANDLE file, LPWSTR name, DWORD name_size, LPDWORD serial,
                                                  LPDWORD max_component, LPDWORD flags, LPWSTR fs_name,
                                                  DWORD fs_name_size) {
    typedef BOOL(WINAPI *F)(HANDLE, LPWSTR, DWORD, LPDWORD, LPDWORD, LPDWORD, LPWSTR, DWORD);
    F f = (F)find("kernel32.dll", "GetVolumeInformationByHandleW");
    if (f) return f(file, name, name_size, serial, max_component, flags, fs_name, fs_name_size);
    SetLastError(ERROR_CALL_NOT_IMPLEMENTED);
    return FALSE;
}

BOOL WINAPI unitech_CreateProcessWithTokenW(HANDLE token, DWORD logon_flags, LPCWSTR app, LPWSTR cmd, DWORD flags,
                                            LPVOID env, LPCWSTR dir, LPSTARTUPINFOW si, LPPROCESS_INFORMATION pi) {
    typedef BOOL(WINAPI *F)(HANDLE, DWORD, LPCWSTR, LPWSTR, DWORD, LPVOID, LPCWSTR, LPSTARTUPINFOW,
                            LPPROCESS_INFORMATION);
    F f = (F)find("advapi32.dll", "CreateProcessWithTokenW");
    if (f) return f(token, logon_flags, app, cmd, flags, env, dir, si, pi);
    SetLastError(ERROR_CALL_NOT_IMPLEMENTED);
    return FALSE;
}

LONG NTAPI unitech_RtlDosPathNameToNtPathName_U_WithStatus(PCWSTR dos, PUNICODE_STRING nt, PWSTR *file_part,
                                                           PVOID reserved) {
    typedef LONG(NTAPI *F)(PCWSTR, PUNICODE_STRING, PWSTR *, PVOID);
    typedef BOOLEAN(NTAPI *G)(PCWSTR, PUNICODE_STRING, PWSTR *, PVOID);
    F f = (F)find("ntdll.dll", "RtlDosPathNameToNtPathName_U_WithStatus");
    G g;
    if (f) return f(dos, nt, file_part, reserved);
    g = (G)find("ntdll.dll", "RtlDosPathNameToNtPathName_U");
    if (g && g(dos, nt, file_part, reserved)) return 0;
    return (LONG)0xC000003AL; /* STATUS_OBJECT_PATH_NOT_FOUND */
}

void *WINAPI unitech_SHCreateMemStream(const BYTE *init, UINT size) {
    typedef void *(WINAPI *F)(const BYTE *, UINT);
    F f = (F)find("shlwapi.dll", "SHCreateMemStream");
    /* Exported only by ordinal (12) before Windows Vista. */
    if (!f) f = (F)find("shlwapi.dll", (const char *)12);
    return f ? f(init, size) : NULL;
}
