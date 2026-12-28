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

/* Windows XP: the same two volume queries the real function makes, through ntdll. */
BOOL WINAPI unitech_GetVolumeInformationByHandleW(HANDLE file, LPWSTR name, DWORD name_size, LPDWORD serial,
                                                  LPDWORD max_component, LPDWORD flags, LPWSTR fs_name,
                                                  DWORD fs_name_size) {
    typedef BOOL(WINAPI *F)(HANDLE, LPWSTR, DWORD, LPDWORD, LPDWORD, LPDWORD, LPWSTR, DWORD);
    typedef LONG(NTAPI *Q)(HANDLE, PVOID, PVOID, ULONG, int);
    typedef ULONG(NTAPI *E)(LONG);
    struct {
        LARGE_INTEGER creation_time;
        ULONG serial;
        ULONG label_length;
        BOOLEAN supports_objects;
        WCHAR label[MAX_PATH + 1];
    } volume;
    struct {
        ULONG attributes;
        LONG max_component;
        ULONG name_length;
        WCHAR name[MAX_PATH + 1];
    } attribute;
    ULONG_PTR io_status[2];
    LONG status;
    ULONG chars;
    F f = (F)find("kernel32.dll", "GetVolumeInformationByHandleW");
    Q query = (Q)find("ntdll.dll", "NtQueryVolumeInformationFile");
    E to_win32 = (E)find("ntdll.dll", "RtlNtStatusToDosError");
    if (f) return f(file, name, name_size, serial, max_component, flags, fs_name, fs_name_size);
    if (!query) {
        SetLastError(ERROR_CALL_NOT_IMPLEMENTED);
        return FALSE;
    }
    if (name || serial) {
        ZeroMemory(&volume, sizeof(volume));
        status = query(file, io_status, &volume, sizeof(volume) - sizeof(WCHAR), 1 /* FileFsVolumeInformation */);
        if (status < 0) {
            SetLastError(to_win32 ? to_win32(status) : ERROR_INVALID_FUNCTION);
            return FALSE;
        }
        if (serial) *serial = volume.serial;
        if (name) {
            chars = volume.label_length / sizeof(WCHAR);
            if (chars >= name_size) {
                SetLastError(ERROR_BAD_LENGTH);
                return FALSE;
            }
            CopyMemory(name, volume.label, chars * sizeof(WCHAR));
            name[chars] = 0;
        }
    }
    if (max_component || flags || fs_name) {
        ZeroMemory(&attribute, sizeof(attribute));
        status = query(file, io_status, &attribute, sizeof(attribute) - sizeof(WCHAR),
                       5 /* FileFsAttributeInformation */);
        if (status < 0) {
            SetLastError(to_win32 ? to_win32(status) : ERROR_INVALID_FUNCTION);
            return FALSE;
        }
        if (max_component) *max_component = (DWORD)attribute.max_component;
        if (flags) *flags = attribute.attributes;
        if (fs_name) {
            chars = attribute.name_length / sizeof(WCHAR);
            if (chars >= fs_name_size) {
                SetLastError(ERROR_BAD_LENGTH);
                return FALSE;
            }
            CopyMemory(fs_name, attribute.name, chars * sizeof(WCHAR));
            fs_name[chars] = 0;
        }
    }
    return TRUE;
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

/* Replaces the YY-Thunks emulation (see unitech/ci/setup-xp-thunks.sh): a dequeued packet whose
 * I/O failed is still a dequeued packet, reported as an entry; only "nothing dequeued" fails. */
BOOL WINAPI unitech_GetQueuedCompletionStatusEx(HANDLE port, LPOVERLAPPED_ENTRY entries, ULONG count,
                                                PULONG removed, DWORD milliseconds, BOOL alertable) {
    typedef BOOL(WINAPI *F)(HANDLE, LPOVERLAPPED_ENTRY, ULONG, PULONG, DWORD, BOOL);
    F f = (F)find("kernel32.dll", "GetQueuedCompletionStatusEx");
    ULONG n;
    if (f) return f(port, entries, count, removed, milliseconds, alertable);
    if (count == 0 || entries == NULL || removed == NULL) {
        SetLastError(ERROR_INVALID_PARAMETER);
        return FALSE;
    }
    *removed = 0;
    for (n = 0; n < count; n++) {
        DWORD bytes = 0;
        ULONG_PTR key = 0;
        LPOVERLAPPED overlapped = NULL;
        BOOL ok = GetQueuedCompletionStatus(port, &bytes, &key, &overlapped, n == 0 ? milliseconds : 0);
        if (!ok && overlapped == NULL) {
            if (n == 0) return FALSE; /* timeout or a failure of the port itself; last error kept */
            break;
        }
        entries[n].lpCompletionKey = key;
        entries[n].lpOverlapped = overlapped;
        entries[n].Internal = overlapped ? overlapped->Internal : 0;
        entries[n].dwNumberOfBytesTransferred = bytes;
    }
    *removed = n;
    return TRUE;
}
