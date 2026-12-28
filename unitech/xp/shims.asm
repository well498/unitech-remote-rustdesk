; UNITECH Remote Suporte - Windows XP build only.
; Defines the import pointer (__imp__Name@N) and the call thunk (_Name@N) of each shimmed API, so
; the linker uses unitech/xp/shims.c instead of importing functions that Windows XP does not
; export (same technique as YY-Thunks). Both symbols are needed: some crates call through the
; pointer, others through the import library thunk, and the Rust "raw-dylib" imports (windows
; crate) use the undecorated pointer name (__imp_Name).
.686
.model flat

DECLARE MACRO name, bytes
    EXTERN _unitech_&name&@&bytes&:PROC
ENDM

POINTER MACRO name, bytes
    PUBLIC __imp__&name&@&bytes&
    __imp__&name&@&bytes& DD _unitech_&name&@&bytes&
ENDM

RAWPOINTER MACRO name, bytes
    PUBLIC __imp_&name&
    __imp_&name& DD _unitech_&name&@&bytes&
ENDM

THUNK MACRO name, bytes
    PUBLIC _&name&@&bytes&
    _&name&@&bytes& PROC
        jmp _unitech_&name&@&bytes&
    _&name&@&bytes& ENDP
ENDM

SHIMS MACRO action
    action GetNamedPipeClientProcessId, 8
    action GetNamedPipeServerProcessId, 8
    action GetNamedPipeServerSessionId, 8
    action GetVolumeInformationByHandleW, 32
    action CreateProcessWithTokenW, 36
    action RtlDosPathNameToNtPathName_U_WithStatus, 16
    action SHCreateMemStream, 8
    action GetQueuedCompletionStatusEx, 24
    action NtDeviceIoControlFile, 40
    action NtCancelIoFileEx, 12
ENDM

SHIMS DECLARE

.data
SHIMS POINTER
SHIMS RAWPOINTER

.code
SHIMS THUNK
END
