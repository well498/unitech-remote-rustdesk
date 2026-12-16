#!/usr/bin/env python3
"""Prints PE header versions and the import table; optionally requires a subsystem version.
Usage: pe-report.py <file> [--require-subsystem 5.1]"""
import sys
import pefile

path = sys.argv[1]
pe = pefile.PE(path)
oh = pe.OPTIONAL_HEADER
sub = f"{oh.MajorSubsystemVersion}.{oh.MinorSubsystemVersion}"
print(f"== {path} machine={hex(pe.FILE_HEADER.Machine)} os={oh.MajorOperatingSystemVersion}.{oh.MinorOperatingSystemVersion} subsystem={sub}")
for kind, attr in (("IMPORT", "DIRECTORY_ENTRY_IMPORT"), ("DELAY", "DIRECTORY_ENTRY_DELAY_IMPORT")):
    for d in getattr(pe, attr, []):
        names = sorted((i.name.decode() if i.name else f"#{i.ordinal}") for i in d.imports)
        print(f"IMP {kind} {d.dll.decode().lower()} {len(names)}: {' '.join(names)}")
if "--require-subsystem" in sys.argv:
    want = sys.argv[sys.argv.index("--require-subsystem") + 1]
    if sub != want:
        sys.exit(f"subsystem version is {sub}, expected {want}")
