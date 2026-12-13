#!/usr/bin/env bash
# Confere as permissões e componentes declarados em um APK do UNITECH Remote Suporte.
# Uso: verificar-permissoes-apk.sh <apk> <suporte|controle>
#
# Toda permissão precisa estar na lista aprovada (unitech/docs/PERMISSOES-ANDROID.md): uma permissão
# nova trazida por plugin ou dependência reprova o build até ser avaliada.
# A variante "suporte" (download direto) não pode declarar nenhuma das permissões que o Google Play
# Protect bloqueia na instalação fora de lojas (SMS, ouvinte de notificações, acessibilidade).
set -euo pipefail
apk="$1"; variante="$2"
bt=$(ls -d "${ANDROID_HOME:-/usr/local/lib/android/sdk}"/build-tools/* | sort -V | tail -1)
aapt2="$bt/aapt2"
xml=$("$aapt2" dump xmltree --file AndroidManifest.xml "$apk")
perms=$("$aapt2" dump permissions "$apk" | sed -n 's/^uses-permission: name='"'"'\([^'"'"']*\)'"'"'.*/\1/p' | sort -u)
echo "Permissões declaradas em $(basename "$apk"):"; echo "$perms" | sed 's/^/  /'

aprovadas="android.permission.ACCESS_NETWORK_STATE
android.permission.FOREGROUND_SERVICE
android.permission.FOREGROUND_SERVICE_MEDIA_PROJECTION
android.permission.FOREGROUND_SERVICE_MICROPHONE
android.permission.FOREGROUND_SERVICE_SPECIAL_USE
android.permission.INTERNET
android.permission.POST_NOTIFICATIONS
android.permission.RECORD_AUDIO
android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS
android.permission.SYSTEM_ALERT_WINDOW
android.permission.WAKE_LOCK
br.com.unitechbrasil.remotesuporte.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"
falha=0
for p in $perms; do
  if ! grep -qxF "$p" <<<"$aprovadas"; then echo "::error::Permissão não aprovada: $p"; falha=1; fi
done
for p in android.permission.READ_SMS android.permission.RECEIVE_SMS android.permission.CAMERA \
         android.permission.RECEIVE_BOOT_COMPLETED android.permission.BIND_NOTIFICATION_LISTENER_SERVICE; do
  if grep -q "$p" <<<"$xml"; then echo "::error::$p presente no manifesto"; falha=1; fi
done
if grep -q 'scheme.*"rustdesk"' <<<"$xml"; then echo "::error::link rustdesk:// ainda registrado"; falha=1; fi
if grep -q 'BootReceiver' <<<"$xml"; then echo "::error::BootReceiver ainda declarado"; falha=1; fi
tem_acess=0; grep -q 'android.permission.BIND_ACCESSIBILITY_SERVICE' <<<"$xml" && tem_acess=1
case "$variante" in
  suporte)  [ $tem_acess = 0 ] || { echo "::error::variante suporte declara serviço de acessibilidade"; falha=1; } ;;
  controle) [ $tem_acess = 1 ] || { echo "::error::variante controle sem o serviço de acessibilidade"; falha=1; } ;;
  *) echo "::error::variante desconhecida: $variante"; exit 2 ;;
esac
echo "Serviço de acessibilidade declarado: $([ $tem_acess = 1 ] && echo sim || echo não) (variante $variante)"
[ $falha = 0 ] && echo "Permissões APROVADAS para a variante $variante" || exit 1
