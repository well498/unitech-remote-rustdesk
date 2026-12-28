#!/usr/bin/env bash
# Downloads the pinned YY-Thunks and VC-LTL5 releases (Chuyu-Team, MIT/EPL) used to build the
# Windows XP/Vista binaries and exports UNITECH_YY_THUNKS / UNITECH_VC_LTL for the build scripts.
# Needs: gh (GH_TOKEN), 7z. Usage: setup-xp-thunks.sh  (run from the repository root)
set -euo pipefail
YY_TAG="${YY_THUNKS_TAG:-v1.1.7}"
LTL_TAG="${VC_LTL_TAG:-v5.2.2}"
mkdir -p .xp-thunks && cd .xp-thunks
gh release download "$YY_TAG" -R Chuyu-Team/YY-Thunks -D yy --clobber
gh release download "$LTL_TAG" -R Chuyu-Team/VC-LTL5 -D ltl --clobber
echo "Downloaded (sha256):"; sha256sum yy/* ltl/*
# Pinned hashes: a changed upstream asset must be reviewed before use.
if [ -n "${XP_THUNKS_SHA256:-}" ]; then
  echo "$XP_THUNKS_SHA256" | sha256sum -c -
fi
for f in yy/*; do case "$f" in *.zip|*.7z) 7z x -y -oyy-x "$f" >/dev/null;; esac; done
for f in ltl/*; do case "$f" in *.zip|*.7z) 7z x -y -oltl-x "$f" >/dev/null;; esac; done
OBJ=$(find yy-x -iname 'YY_Thunks_for_WinXP.obj' | grep -i '/x86/' | head -1)
LTL=$(find ltl-x -type d -ipath '*TargetPlatform/5.1.2600.0/lib/Win32' | head -1)
test -n "$OBJ" || { echo "YY_Thunks_for_WinXP.obj (x86) not found"; find yy-x | head -50; exit 1; }
test -n "$LTL" || { echo "VC-LTL 5.1.2600.0 Win32 not found"; find ltl-x -maxdepth 3 | head -50; exit 1; }
# YY-Thunks' GetQueuedCompletionStatusEx loses a completion packet whose I/O failed (it returns
# FALSE where Windows returns TRUE with the failed entry), which makes tokio abort on any broken
# pipe or reset socket. unitech/xp/shims.c carries a correct one; rename theirs out of the way
# (same length, so the object stays valid).
python3 - "$OBJ" <<'PY'
import sys
path = sys.argv[1]
data = open(path, "rb").read()
total = 0
for old, new in (
    (b"GetQueuedCompletionStatusEx@24", b"GetQueuedCompletionStatusEX@24"),
    # the undecorated import pointer (used by Rust raw-dylib imports)
    (b"__imp_GetQueuedCompletionStatusEx\x00", b"__imp_GetQueuedCompletionStatusEX\x00"),
    # NtCancelIoFileEx: replaced by unitech/xp/shims.c (YY-Thunks cannot cancel one request).
    (b"NtCancelIoFileEx@12", b"NtCancelIoFileEX@12"),
    (b"__imp_NtCancelIoFileEx\x00", b"__imp_NtCancelIoFileEX\x00"),
):
    count = data.count(old)
    print("YY-Thunks symbol renamed:", old, count)
    if count == 0:
        sys.exit("symbol not found in the YY-Thunks object")
    data = data.replace(old, new)
    total += count
open(path, "wb").write(data)
PY
echo "UNITECH_YY_THUNKS=$(cygpath -w "$(realpath "$OBJ")")" >> "$GITHUB_ENV"
echo "UNITECH_VC_LTL=$(cygpath -w "$(realpath "$LTL")")" >> "$GITHUB_ENV"
echo "thunks: $OBJ"; echo "vc-ltl: $LTL"
find yy-x -iname '*Analyzer*' | head -5 || true
