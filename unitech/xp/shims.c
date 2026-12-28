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

/* ---------------------------------------------------------------------------------------------
 * Socket readiness on Windows XP.
 *
 * The async runtime (mio) waits for socket events with AFD poll requests and, whenever the set
 * of events it wants for a socket changes, cancels that one pending request with
 * NtCancelIoFileEx. Windows XP cannot cancel one request, and the YY-Thunks fallback answers
 * "not found" without cancelling anything, which mio reads as "already completed": the socket is
 * then never polled for the new events (seen on real Windows XP as sessions that stop receiving
 * and end with "Timeout").
 *
 * AFD itself offers what is needed, on every Windows version: a new *exclusive* poll on a socket
 * completes the exclusive poll already pending on it (the technique libuv used on Windows XP).
 * So, only where NtCancelIoFileEx does not exist:
 *   - every AFD poll is made exclusive, and its (status block -> AFD handle, socket) is remembered;
 *   - cancelling a status block submits a throw-away exclusive poll on that socket, with no
 *     completion-port context, which makes Windows complete the real one as cancelled.
 * On Windows Vista and later both functions go straight to Windows.
 */
#define UNITECH_IOCTL_AFD_POLL 0x00012024
#define UNITECH_AFD_POLL_ALL 0x000001FF
#define UNITECH_STATUS_PENDING ((LONG)0x00000103)
#define UNITECH_STATUS_NOT_FOUND ((LONG)0xC0000225)
#define UNITECH_SLOTS 4096
#define UNITECH_PROBES 32

typedef struct {
    LONG status;
    ULONG_PTR information;
} unitech_iosb;

typedef struct {
    LARGE_INTEGER timeout;
    ULONG number_of_handles;
    ULONG exclusive;
    HANDLE handle;
    ULONG events;
    LONG status;
} unitech_afd_poll_info;

typedef struct {
    unitech_iosb iosb;
    unitech_afd_poll_info info;
} unitech_dummy_poll;

typedef LONG(NTAPI *unitech_ioctl_fn)(HANDLE, HANDLE, PVOID, PVOID, PVOID, ULONG, PVOID, ULONG, PVOID, ULONG);
typedef LONG(NTAPI *unitech_cancel_ex_fn)(HANDLE, PVOID, PVOID);
typedef LONG(NTAPI *unitech_cancel_fn)(HANDLE, PVOID);

static struct {
    PVOID iosb;
    HANDLE afd;
    HANDLE socket;
} unitech_polls[UNITECH_SLOTS];

static struct {
    HANDLE socket;
    unitech_dummy_poll *poll;
} unitech_dummies[UNITECH_SLOTS];

static volatile LONG unitech_afd_lock;
static volatile LONG unitech_nt_ready;
static unitech_ioctl_fn unitech_real_ioctl;
static unitech_cancel_ex_fn unitech_real_cancel_ex;
static unitech_cancel_fn unitech_real_cancel;

static void unitech_nt_init(void) {
    if (unitech_nt_ready) return;
    unitech_real_ioctl = (unitech_ioctl_fn)find("ntdll.dll", "NtDeviceIoControlFile");
    unitech_real_cancel_ex = (unitech_cancel_ex_fn)find("ntdll.dll", "NtCancelIoFileEx");
    unitech_real_cancel = (unitech_cancel_fn)find("ntdll.dll", "NtCancelIoFile");
    InterlockedExchange(&unitech_nt_ready, 1);
}

static void unitech_lock(void) {
    while (InterlockedExchange(&unitech_afd_lock, 1)) Sleep(0);
}

static void unitech_unlock(void) {
    InterlockedExchange(&unitech_afd_lock, 0);
}

static unsigned unitech_slot(PVOID key) {
    ULONG_PTR value = (ULONG_PTR)key;
    return (unsigned)((value >> 3) ^ (value >> 15)) % UNITECH_SLOTS;
}

LONG NTAPI unitech_NtDeviceIoControlFile(HANDLE file, HANDLE event, PVOID apc_routine, PVOID apc_context,
                                         PVOID iosb, ULONG code, PVOID input, ULONG input_size, PVOID output,
                                         ULONG output_size) {
    unitech_nt_init();
    if (!unitech_real_cancel_ex && code == UNITECH_IOCTL_AFD_POLL && input && iosb &&
        input_size >= sizeof(unitech_afd_poll_info)) {
        unitech_afd_poll_info *info = (unitech_afd_poll_info *)input;
        unsigned start = unitech_slot(iosb), i, chosen = start;
        info->exclusive = TRUE;
        unitech_lock();
        for (i = 0; i < UNITECH_PROBES; i++) {
            unsigned slot = (start + i) % UNITECH_SLOTS;
            if (unitech_polls[slot].iosb == iosb || unitech_polls[slot].iosb == NULL) {
                chosen = slot;
                break;
            }
        }
        unitech_polls[chosen].iosb = iosb;
        unitech_polls[chosen].afd = file;
        unitech_polls[chosen].socket = info->handle;
        unitech_unlock();
    }
    return unitech_real_ioctl(file, event, apc_routine, apc_context, iosb, code, input, input_size, output,
                              output_size);
}

LONG NTAPI unitech_NtCancelIoFileEx(HANDLE file, PVOID iosb, PVOID result) {
    HANDLE afd = NULL, socket = NULL;
    unitech_dummy_poll *dummy = NULL;
    unsigned start, i, chosen;
    LONG status;
    unitech_nt_init();
    if (unitech_real_cancel_ex) return unitech_real_cancel_ex(file, iosb, result);
    if (!iosb) return unitech_real_cancel ? unitech_real_cancel(file, result) : UNITECH_STATUS_NOT_FOUND;
    if (((unitech_iosb *)iosb)->status != UNITECH_STATUS_PENDING) return UNITECH_STATUS_NOT_FOUND;

    unitech_lock();
    start = unitech_slot(iosb);
    for (i = 0; i < UNITECH_PROBES; i++) {
        unsigned slot = (start + i) % UNITECH_SLOTS;
        if (unitech_polls[slot].iosb == iosb) {
            afd = unitech_polls[slot].afd;
            socket = unitech_polls[slot].socket;
            break;
        }
    }
    if (afd) {
        /* One throw-away request per socket, reused once Windows has completed it. */
        start = unitech_slot(socket);
        chosen = start;
        for (i = 0; i < UNITECH_PROBES; i++) {
            unsigned slot = (start + i) % UNITECH_SLOTS;
            if (unitech_dummies[slot].socket == socket || unitech_dummies[slot].poll == NULL) {
                chosen = slot;
                break;
            }
        }
        dummy = unitech_dummies[chosen].poll;
        if (!dummy || unitech_dummies[chosen].socket != socket || dummy->iosb.status == UNITECH_STATUS_PENDING) {
            /* Still owned by Windows (or by another socket): leave it alone and take a new one. */
            dummy = (unitech_dummy_poll *)HeapAlloc(GetProcessHeap(), HEAP_ZERO_MEMORY, sizeof(*dummy));
            unitech_dummies[chosen].socket = socket;
            unitech_dummies[chosen].poll = dummy;
        }
        if (dummy) {
            dummy->iosb.status = UNITECH_STATUS_PENDING;
            dummy->iosb.information = 0;
            dummy->info.timeout.QuadPart = 0x7FFFFFFFFFFFFFFFLL;
            dummy->info.number_of_handles = 1;
            dummy->info.exclusive = TRUE;
            dummy->info.handle = socket;
            dummy->info.events = UNITECH_AFD_POLL_ALL;
            dummy->info.status = 0;
        }
    }
    unitech_unlock();

    if (!afd || !dummy) return UNITECH_STATUS_NOT_FOUND;
    /* No APC context: the completion of this request is not posted to the completion port. */
    status = unitech_real_ioctl(afd, NULL, NULL, NULL, &dummy->iosb, UNITECH_IOCTL_AFD_POLL, &dummy->info,
                                sizeof(dummy->info), &dummy->info, sizeof(dummy->info));
    if (status != UNITECH_STATUS_PENDING) dummy->iosb.status = status;
    return status < 0 ? status : 0;
}
