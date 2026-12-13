#!/usr/bin/env bash
# UNITECH Remote Suporte - testes do APK no emulador Android (executado pelo android-emulator-runner).
# Uso: e2e-android.sh <apk> <application_id> <pasta_saida>
set -u
APK="$1"; PKG="$2"; OUT="$3"
mkdir -p "$OUT"
RES="$OUT/resultados-android.md"
echo "| ID | Teste | Resultado | Detalhe |" > "$RES"; echo "|---|---|---|---|" >> "$RES"
FAIL=0
rec() { echo "[$3] $1 $2 $4"; echo "| $1 | $2 | $3 | ${4//|//} |" >> "$RES"; [ "$3" = "REPROVADO" ] && FAIL=1; return 0; }
chk() { if [ "$3" = 1 ]; then rec "$1" "$2" APROVADO "$4"; else rec "$1" "$2" REPROVADO "$4"; fi; }
shot() {
  adb exec-out screencap -p > "$OUT/$1.png" 2>/dev/null
  python3 - "$OUT/$1.png" "$1" <<'PYEOF' 2>/dev/null
import base64, io, sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("RGB"); im.thumbnail((360, 720))
b = io.BytesIO(); im.save(b, "JPEG", quality=60)
print("##CAPTURA", sys.argv[2], base64.b64encode(b.getvalue()).decode())
PYEOF
}
dump_raw() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml "$OUT/ui.xml" >/dev/null 2>&1; }
dismiss_system_dialogs() { # diálogos do próprio Android do emulador ("... isn't responding")
  for k in 1 2 3; do
    dump_raw
    grep -qE "isn.t responding|não está respondendo" "$OUT/ui.xml" 2>/dev/null || return 0
    echo "fechando diálogo do sistema (tentativa $k)"
    python3 - "$OUT/ui.xml" <<'PYEOF' | { read -r x y && [ -n "$x" ] && adb shell input tap "$x" "$y"; }
import re, sys
xml = open(sys.argv[1], encoding="utf-8", errors="ignore").read()
for node in re.findall(r"<node [^>]*>", xml):
    if re.search(r'(text|content-desc)="(Wait|Aguardar)"', node):
        x1, y1, x2, y2 = map(int, re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', node).groups())
        print((x1 + x2) // 2, (y1 + y2) // 2); break
PYEOF
    sleep 3
  done
}
dump() { dismiss_system_dialogs; dump_raw; cp "$OUT/ui.xml" "$OUT/ui-$1.xml" 2>/dev/null; }
has() { grep -q "$1" "$OUT/ui.xml" 2>/dev/null; }
tap_text() { # toca o centro do primeiro nó cujo texto/descrição contém $1
  dump tap
  python3 - "$OUT/ui.xml" "$1" <<'EOF' | { read -r x y && [ -n "$x" ] && adb shell input tap "$x" "$y"; }
import re, sys
xml = open(sys.argv[1], encoding="utf-8", errors="ignore").read()
for node in re.findall(r"<node [^>]*>", xml):
    t = re.search(r' text="([^"]*)"', node).group(1) + re.search(r' content-desc="([^"]*)"', node).group(1)
    if sys.argv[2] in t:
        x1, y1, x2, y2 = map(int, re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', node).groups())
        print((x1 + x2) // 2, (y1 + y2) // 2)
        break
EOF
}

. unitech/config/servidor-padrao.env
adb wait-for-device
adb shell 'while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done'
sleep 45  # o launcher do emulador recém-iniciado costuma travar alguns segundos
adb shell settings put global window_animation_scale 0 >/dev/null 2>&1

# A1 instalação (permissões em tempo de execução concedidas só para automatizar; as permissões
# sensíveis do Android - captura de tela e acessibilidade - continuam exigindo o usuário)
out=$(adb install -r -g "$APK" 2>&1); echo "$out"
chk A1 "Instalação do APK ($(basename "$APK"))" "$(echo "$out" | grep -q Success && echo 1 || echo 0)" "$(echo "$out" | tail -1)"
pkgline=$(adb shell pm list packages "$PKG" | tr -d '\r')
chk A1b "Identificador próprio do aplicativo" "$([ "$pkgline" = "package:$PKG" ] && echo 1 || echo 0)" "$pkgline"
label=$(adb shell dumpsys package "$PKG" | grep -m1 -o 'versionName=[^ ]*' | tr -d '\r')

# A2 abertura
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 30
pid=$(adb shell pidof "$PKG" | tr -d '\r')
shot 01-tela-inicial
chk A2 "Aplicativo abre e permanece em execução" "$([ -n "$pid" ] && echo 1 || echo 0)" "pid=$pid $label"

# A3 interface em português e nome do produto
dump inicial
pt=0; has 'ID Remoto' && pt=1; has 'Conexão' && pt=1
chk A3 "Interface em português do Brasil" "$pt" "ID Remoto/Conexão na tela"
nm=$(adb shell dumpsys package "$PKG" | grep -c "UNITECH" | tr -d '\r')
has 'UNITECH Remote Suporte' && t=1 || t=0
chk A3b "Nome UNITECH Remote Suporte na tela" "$t" ""

# A4 pedido de conexão pelo servidor UNITECH (dispositivo simulado online no servidor)
python3 unitech/tests/fake_peer.py "$UNITECH_ID_SERVER" 150 "$OUT/peer-id.txt" "$OUT/peer-eventos.txt" > "$OUT/fake-peer.log" 2>&1 &
FP=$!
for i in $(seq 1 30); do [ -s "$OUT/peer-id.txt" ] && break; sleep 1; done
PEER=$(cat "$OUT/peer-id.txt" 2>/dev/null)
dump antes-id
read -r EX EY AX AY < <(python3 - "$OUT/ui.xml" <<'PYEOF'
import re, sys
xml = open(sys.argv[1], encoding="utf-8", errors="ignore").read()
for node in re.findall(r"<node [^>]*>", xml):
    if 'class="android.widget.EditText"' in node:
        x1, y1, x2, y2 = map(int, re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', node).groups())
        print((x1 + x2) // 2, (y1 + y2) // 2, x2 + 45, (y1 + y2) // 2)
        break
PYEOF
)
echo "campo do ID em $EX,$EY; seta em $AX,$AY"
adb shell input tap "$EX" "$EY"; sleep 2
adb shell input text "$PEER"; sleep 1
shot 02-id-digitado
dump id-digitado
echo "--- textos na tela após digitar o ID:"; grep -oE '(text|content-desc|class|bounds)="[^"]*"' "$OUT/ui.xml" | paste - - - - | grep -v 'text="" content-desc="" class="android.view.View"' | head -40
adb shell input keyevent 66
sleep 6
dump apos-enter
if ! [ -s "$OUT/peer-eventos.txt" ]; then
  # Enter pode não enviar em alguns teclados: toca a seta "conectar" (à direita do campo do ID)
  python3 - "$OUT/ui.xml" <<'PYEOF' | { read -r x y && [ -n "$x" ] && echo "tocando seta em $x,$y" && adb shell input tap "$x" "$y"; }
import re, sys
xml = open(sys.argv[1], encoding="utf-8", errors="ignore").read()
for node in re.findall(r"<node [^>]*>", xml):
    if 'class="android.widget.EditText"' in node:
        x1, y1, x2, y2 = map(int, re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', node).groups())
        print(x2 + 75, (y1 + y2) // 2)
        break
PYEOF
fi
for i in $(seq 1 40); do [ -s "$OUT/peer-eventos.txt" ] && break; sleep 1; done
shot 03-conectando
dump conectando
echo "--- textos na tela ao conectar:"; grep -oE '(text|content-desc|class|bounds)="[^"]*"' "$OUT/ui.xml" | paste - - - - | grep -v 'text="" content-desc="" class="android.view.View"' | head -40
echo "--- dispositivo simulado:"; cat "$OUT/fake-peer.log"
echo "--- log do aplicativo (rede):"; adb logcat -d | grep -iE "rendezvous|punch|relay|connect|hbb|21116|unitech" | tail -40
ev=$(head -3 "$OUT/peer-eventos.txt" 2>/dev/null | tr '\n' ' ')
chk A4 "Android alcança o servidor UNITECH com a chave correta e o pedido de conexão é encaminhado" "$([ -n "$ev" ] && echo 1 || echo 0)" "servidor=$UNITECH_ID_SERVER destino=$PEER eventos: $ev"
# o dispositivo simulado não completa a sessão: aguarda o aviso de falha e fecha a sessão
for i in $(seq 1 12); do dump_raw; grep -qE '"(OK|Cancelar)"' "$OUT/ui.xml" && break; sleep 5; done
tap_text 'OK'; sleep 3
tap_text 'Cancelar'; sleep 2
for i in 1 2 3; do dump_raw; grep -q 'Configura' "$OUT/ui.xml" && break; adb shell input keyevent 4; sleep 2; done
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 5

# A5 configurações de infraestrutura ocultas
tap_text 'Configurações'; sleep 4
dump configuracoes; shot 04-configuracoes
for i in 1 2 3; do adb shell input swipe 500 1500 500 500 300; sleep 1; done
dump configuracoes2; shot 05-configuracoes-fim
cat "$OUT/ui-configuracoes.xml" "$OUT/ui-configuracoes2.xml" > "$OUT/ui.xml" 2>/dev/null
srv=0; has 'Servidor ID/Relay' && srv=1; has "$UNITECH_ID_SERVER" && srv=1; has '189.24.32.140' && srv=1
set_ok=0; has 'Configurações' && set_ok=1
adv=0; for t in 'Implantar' 'Desabilitar UDP' 'hole punching' 'fallback TLS' 'WebRTC'; do has "$t" && adv=1; done
chk A5b "Opções avançadas de rede ocultas (implantar, UDP, hole punching, TLS, WebRTC)" "$([ $set_ok = 1 ] && [ $adv = 0 ] && echo 1 || echo 0)" "visível=$adv"
chk A5 "Servidor, relay e chave ocultos nas configurações" "$([ $set_ok = 1 ] && [ $srv = 0 ] && echo 1 || echo 0)" "tela de configurações aberta=$set_ok servidor visível=$srv"

# A6 estabilidade
pid2=$(adb shell pidof "$PKG" | tr -d '\r')
chk A6 "Sem travamento durante os testes" "$([ -n "$pid2" ] && echo 1 || echo 0)" "pid=$pid2"
adb logcat -d > "$OUT/logcat.txt" 2>/dev/null
grep -E "FATAL EXCEPTION|SIGSEGV|panicked" "$OUT/logcat.txt" | grep -i -E "unitech|rustdesk|flutter_hbb" | head -5 > "$OUT/falhas.txt"
chk A7 "Sem falhas fatais no log do Android" "$([ -s "$OUT/falhas.txt" ] && echo 0 || echo 1)" "$(head -1 "$OUT/falhas.txt")"

kill $FP 2>/dev/null
# Suíte de regressão obrigatória (unitech/docs/REGRESSAO-OBRIGATORIA.md)
for id in A1 A1b A2 A3 A3b A4 A5 A5b A6 A7; do
  grep -q "^| $id |" "$RES" || rec "$id" "Teste obrigatório não executado" REPROVADO ""
done
cat "$RES"; [ -n "${GITHUB_STEP_SUMMARY:-}" ] && cat "$RES" >> "$GITHUB_STEP_SUMMARY"
exit $FAIL
