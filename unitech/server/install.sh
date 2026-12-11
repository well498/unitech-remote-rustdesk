#!/usr/bin/env bash
# UNITECH Remote - instalação do servidor (hbbs + hbbr) em Linux com systemd.
# Uso: sudo ./install.sh <ENDERECO_DO_RELAY>
#   ENDERECO_DO_RELAY: IP ou nome DNS pelo qual os clientes alcançam este servidor
#   (ex.: 192.168.0.50 na rede local, ou remoto.unitechbrasil.com.br pela internet).
# Execute a partir da pasta que contém hbbs, hbbr, rustdesk-utils e systemd/.
set -euo pipefail

RELAY_HOST="${1:-}"
APP_DIR=/opt/unitech-remote-server
DATA_DIR=/var/lib/unitech-remote-server
CONF_DIR=/etc/unitech-remote-server
SVC_USER=unitech-remote
HERE="$(cd "$(dirname "$0")" && pwd)"

if [[ $EUID -ne 0 ]]; then echo "Execute como root (sudo)." >&2; exit 1; fi
if [[ -z "$RELAY_HOST" ]]; then echo "Uso: sudo $0 <ENDERECO_DO_RELAY>" >&2; exit 1; fi
for f in hbbs hbbr rustdesk-utils systemd/unitech-hbbs.service systemd/unitech-hbbr.service; do
  [[ -e "$HERE/$f" ]] || { echo "Arquivo ausente: $HERE/$f" >&2; exit 1; }
done
command -v systemctl >/dev/null || { echo "systemd não encontrado." >&2; exit 1; }

id "$SVC_USER" &>/dev/null || useradd --system --home-dir "$DATA_DIR" --shell /usr/sbin/nologin "$SVC_USER"
install -d -m 0755 "$APP_DIR" "$CONF_DIR"
install -d -m 0700 -o "$SVC_USER" -g "$SVC_USER" "$DATA_DIR"
install -m 0755 "$HERE/hbbs" "$HERE/hbbr" "$HERE/rustdesk-utils" "$APP_DIR/"
printf 'RELAY_HOST=%s\n' "$RELAY_HOST" > "$CONF_DIR/server.env"
install -m 0644 "$HERE/systemd/unitech-hbbs.service" "$HERE/systemd/unitech-hbbr.service" /etc/systemd/system/

systemctl daemon-reload
# Ordem obrigatória: o HBBS cria a chave; só então o HBBR inicia e lê a mesma chave.
systemctl enable --now unitech-hbbs.service
for _ in $(seq 1 40); do [[ -s "$DATA_DIR/id_ed25519.pub" ]] && break; sleep 0.5; done
[[ -f "$DATA_DIR/id_ed25519" ]] && chmod 0600 "$DATA_DIR/id_ed25519"
systemctl enable unitech-hbbr.service
systemctl restart unitech-hbbr.service
echo
echo "Servidor UNITECH Remote instalado. Relay: $RELAY_HOST"
if [[ -s "$DATA_DIR/id_ed25519.pub" ]]; then
  echo "Chave pública (configure nos clientes):"
  cat "$DATA_DIR/id_ed25519.pub"; echo
else
  echo "Chave ainda não gerada; verifique: journalctl -u unitech-hbbs" >&2
fi
echo "IMPORTANTE: faça backup de $DATA_DIR/id_ed25519 (chave privada)."
echo "Portas a liberar: TCP 21115-21117, UDP 21116 (21118-21119 só para cliente web)."
