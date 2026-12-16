; UNITECH Remote Suporte - Windows XP build only.
; Defines the import pointers of the shimmed APIs so the linker uses unitech/xp/shims.c instead of
; importing functions that Windows XP does not export (same technique as YY-Thunks).
.686
.model flat

SHIM MACRO name, bytes
    EXTERN _unitech_&name&@&bytes&:PROC
    PUBLIC __imp__&name&@&bytes&
    __imp__&name&@&bytes& DD _unitech_&name&@&bytes&
ENDM

.data
SHIM GetNamedPipeClientProcessId, 8
SHIM GetNamedPipeServerProcessId, 8
SHIM GetNamedPipeServerSessionId, 8
SHIM GetVolumeInformationByHandleW, 32
SHIM CreateProcessWithTokenW, 36
SHIM RtlDosPathNameToNtPathName_U_WithStatus, 16
SHIM SHCreateMemStream, 8
END
