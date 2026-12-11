#!/usr/bin/env python3
"""Relatório de licenças de terceiros (Markdown).

    license_report.py rust <saida-json-do-cargo-license> "<título>"
    license_report.py dart <flutter/pubspec.lock> "<título>"
"""
import collections
import glob
import json
import os
import re
import sys

# Licenças conhecidas como compatíveis com distribuição sob AGPL-3.0.
COMPATIBLE = re.compile(
    r"^(MIT|MIT-0|Apache-2\.0|Apache-2\.0 WITH LLVM-exception|BSD-1-Clause|BSD-2-Clause|BSD-3-Clause|"
    r"ISC|Zlib|0BSD|Unlicense|CC0-1\.0|MPL-2\.0|BSL-1\.0|Unicode-DFS-2016|Unicode-3\.0|"
    r"LGPL-2\.1(-or-later)?|LGPL-3\.0(-or-later)?|GPL-3\.0(-or-later)?|AGPL-3\.0(-or-later|-only)?|"
    r"OpenSSL|CDLA-Permissive-2\.0|NCSA|WTFPL|bzip2-1\.0\.6)$"
)


def classify(expr):
    if not expr:
        return "VERIFICAR"
    # "A OR B": basta uma opção compatível; "A AND B": todas precisam ser.
    expr = expr.replace("/", " OR ").replace("(", "").replace(")", "")
    for alt in expr.split(" OR "):
        parts = [p.strip() for p in alt.split(" AND ")]
        if all(COMPATIBLE.match(p) for p in parts):
            return "compatível"
    return "VERIFICAR"


def rust(path):
    data = json.load(open(path, encoding="utf-8"))
    return [(d["name"], d["version"], d.get("license") or "", d.get("repository") or "") for d in data]


def detect(text):
    t = text[:4000]
    if "GNU AFFERO GENERAL PUBLIC LICENSE" in t:
        return "AGPL-3.0"
    if "GNU LESSER GENERAL PUBLIC LICENSE" in t:
        return "LGPL"
    if "GNU GENERAL PUBLIC LICENSE" in t:
        return "GPL"
    if "Apache License" in t:
        return "Apache-2.0"
    if "Mozilla Public License" in t:
        return "MPL-2.0"
    if "Permission is hereby granted, free of charge" in t:
        return "MIT"
    if "Redistribution and use in source and binary forms" in t:
        return "BSD-3-Clause" if "Neither the name" in t or "endorse or promote" in t else "BSD-2-Clause"
    if "Permission to use, copy, modify, and/or distribute" in t:
        return "ISC"
    return ""


def dart(lock):
    cache = os.environ.get("PUB_CACHE") or (
        os.path.join(os.environ.get("LOCALAPPDATA", ""), "Pub", "Cache") if os.name == "nt"
        else os.path.expanduser("~/.pub-cache"))
    text = open(lock, encoding="utf-8").read()
    rows = []
    for m in re.finditer(r"\n  ([a-zA-Z0-9_]+):\n(?:    .*\n|      .*\n)*?    source: (\w+)\n    version: \"([^\"]+)\"", text):
        name, source, version = m.group(1), m.group(2), m.group(3)
        lic, where = "", source
        if source == "hosted":
            cands = glob.glob(os.path.join(cache, "hosted", "*", f"{name}-{version}", "LICENSE*"))
        elif source == "git":
            cands = glob.glob(os.path.join(cache, "git", f"{name}-*", "**", "LICENSE*"), recursive=True)
        else:
            cands = []
        if source == "sdk":
            lic = "BSD-3-Clause"  # pacotes do SDK Flutter/Dart
        for c in cands:
            try:
                lic = detect(open(c, encoding="utf-8", errors="ignore").read())
            except OSError:
                pass
            if lic:
                break
        rows.append((name, version, lic, where))
    return rows


def main():
    kind, path, title = sys.argv[1], sys.argv[2], sys.argv[3]
    rows = rust(path) if kind == "rust" else dart(path)
    counts = collections.Counter(r[2] or "(não identificada)" for r in rows)
    flagged = [r for r in rows if classify(r[2]) != "compatível"]
    print(f"# Licenças de terceiros — {title}\n")
    print(f"Total de pacotes: {len(rows)}. Pacotes a verificar manualmente: {len(flagged)}.\n")
    print("| Licença | Pacotes |\n|---|---|")
    for k, v in counts.most_common():
        print(f"| {k} | {v} |")
    if flagged:
        print("\n## A verificar\n\n| Pacote | Versão | Licença declarada | Origem |\n|---|---|---|---|")
        for r in sorted(flagged):
            print(f"| {r[0]} | {r[1]} | {r[2] or '(não identificada)'} | {r[3]} |")
    print("\n## Lista completa\n\n| Pacote | Versão | Licença | Situação |\n|---|---|---|---|")
    for r in sorted(rows):
        print(f"| {r[0]} | {r[1]} | {r[2] or '(não identificada)'} | {classify(r[2])} |")


if __name__ == "__main__":
    main()
