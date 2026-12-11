#!/usr/bin/env python3
"""Verificação estática: o cliente/servidor UNITECH não usam a infraestrutura pública do RustDesk
como padrão. Falha (exit 1) se alguma condição deixar de valer."""
import re
import sys

UPSTREAM_KEY = "OeVuKk5nlHiXp+APNn0Y3pC1Iwpwn44JGqrQCsWqmBw="
fails = []


def read(p):
    return open(p, encoding="utf-8").read()


cfg = read("libs/hbb_common/src/config.rs")
m = re.search(r"pub const RENDEZVOUS_SERVERS[^;]*;", cfg, re.S)
if not m or "rustdesk.com" in m.group(0):
    fails.append("RENDEZVOUS_SERVERS aponta para rustdesk.com")
if UPSTREAM_KEY in cfg:
    fails.append("RS_PUB_KEY ainda é a chave pública do RustDesk")
if 'APP_NAME: RwLock<String> = RwLock::new("UNITECH-Remote"' not in cfg:
    fails.append("APP_NAME não é UNITECH-Remote")
u = read("src/unitech.rs")
for needle in ['("register-device", "N"', '("allow-auto-update", "N"', '("lang", "pt-br"']:
    if needle not in u:
        fails.append(f"src/unitech.rs sem {needle}")
if "crate::unitech::apply_builtin_config();" not in read("src/common.rs"):
    fails.append("load_custom_client() não aplica as configurações UNITECH")
if "if !get_ipv6_punch_enabled()" not in read("src/common.rs"):
    fails.append("sondagem IPv6 via STUN público não está condicionada")
if "UNITECH_ALLOW_UPDATE_CHECK" not in read("server/src/common.rs"):
    fails.append("hbbs ainda consulta api.rustdesk.com diariamente")

for f in fails:
    print("FALHA:", f)
print("OK" if not fails else f"{len(fails)} falha(s)")
sys.exit(1 if fails else 0)
