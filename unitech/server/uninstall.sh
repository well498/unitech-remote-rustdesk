#!/usr/bin/env bash
# Remove serviços e binários. Mantém /var/lib/unitech-remote-server (chaves e banco de IDs).
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Execute como root (sudo)." >&2; exit 1; }
systemctl disable --now unitech-hbbs.service unitech-hbbr.service 2>/dev/null || true
rm -f /etc/systemd/system/unitech-hbbs.service /etc/systemd/system/unitech-hbbr.service
systemctl daemon-reload
rm -rf /opt/unitech-remote-server
echo "Removido. Dados preservados em /var/lib/unitech-remote-server e /etc/unitech-remote-server."
