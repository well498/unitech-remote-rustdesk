#!/usr/bin/env bash
# UNITECH Remote - servidor de HOMOLOGAÇÃO temporário (sem instalar nada, sem root).
# Roda hbbs + hbbr em primeiro plano a partir desta pasta; Ctrl+C encerra os dois.
# Uso: ./homologacao.sh [ENDERECO_DO_RELAY]
#   ENDERECO_DO_RELAY: IP/nome pelo qual os clientes alcançam esta máquina
#   (padrão: primeiro IPv4 da máquina). Dados (chaves, banco de IDs) ficam em ./dados-homologacao
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
RELAY_HOST="${1:-$(hostname -I 2>/dev/null | awk '{print $1}')}"
DATA="$HERE/dados-homologacao"
[[ -n "$RELAY_HOST" ]] || { echo "Informe o endereço: $0 <IP>" >&2; exit 1; }
for b in hbbs hbbr; do [[ -x "$HERE/$b" ]] || { echo "Binário ausente: $HERE/$b" >&2; exit 1; }; done
mkdir -p "$DATA" && chmod 700 "$DATA" && cd "$DATA"

# Ordem obrigatória: o HBBS cria a chave; só então o HBBR inicia e lê a mesma chave.
"$HERE/hbbs" -r "$RELAY_HOST:21117" -k _ > hbbs.log 2>&1 &
HBBS=$!
HBBR=
trap 'kill $HBBS $HBBR 2>/dev/null; echo; echo "Servidor de homologação encerrado."' EXIT
trap 'exit 130' INT TERM
for _ in $(seq 1 40); do [[ -s id_ed25519.pub ]] && break; sleep 0.5; done
"$HERE/hbbr" -k _ > hbbr.log 2>&1 &
HBBR=$!
sleep 1
chmod 600 id_ed25519 2>/dev/null || true
cat <<INFO

=== Servidor UNITECH Remote (HOMOLOGAÇÃO) em execução ===
Servidor de ID .....: $RELAY_HOST
Servidor de Relay ..: $RELAY_HOST
Key ................: $(cat id_ed25519.pub 2>/dev/null || echo '(não gerada - veja hbbs.log)')
Logs ...............: $DATA/hbbs.log e hbbr.log
Portas .............: TCP 21115-21117 e UDP 21116 (libere no firewall desta máquina)
Ctrl+C para encerrar.

INFO
wait
