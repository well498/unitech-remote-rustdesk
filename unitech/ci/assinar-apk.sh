#!/usr/bin/env bash
# Assina um APK do UNITECH Remote Suporte.
# Uso: assinar-apk.sh <apk_sem_assinatura_final> <arch>
# Com os segredos (KS_B64, KS_PASS, KEY_ALIAS, KEY_PASS) assina com a chave da UNITECH.
# Sem eles, mantém a assinatura de depuração do Gradle e marca o arquivo como TESTE.
# A chave nunca é gravada no repositório: existe só em um arquivo temporário do runner.
set -euo pipefail
in="$1"; arch="$2"
bt=$(ls -d "${ANDROID_HOME:-/usr/local/lib/android/sdk}"/build-tools/* | sort -V | tail -1)
dir=$(dirname "$in")
if [ -n "${KS_B64:-}" ] && [ -n "${KS_PASS:-}" ] && [ -n "${KEY_ALIAS:-}" ]; then
  out="$dir/UNITECH-Remote-Suporte-Android-$arch.apk"
  umask 077
  ks=$(mktemp --suffix=.jks)
  trap 'rm -f "$ks"' EXIT
  printf '%s' "$KS_B64" | base64 -d > "$ks"
  "$bt/zipalign" -f -p 4 "$in" "$dir/aligned.apk"
  "$bt/apksigner" sign --ks "$ks" --ks-key-alias "$KEY_ALIAS" \
    --ks-pass env:KS_PASS --key-pass env:"$( [ -n "${KEY_PASS:-}" ] && echo KEY_PASS || echo KS_PASS )" \
    --out "$out" "$dir/aligned.apk"
  rm -f "$dir/aligned.apk"
  echo "Assinado com a chave da UNITECH: $out"
else
  out="$dir/UNITECH-Remote-Suporte-Android-$arch-TESTE.apk"
  cp "$in" "$out"
  echo "::warning::Segredos de assinatura ausentes: $out usa a chave de DEPURAÇÃO (somente testes, não distribuir)."
fi
echo "build-tools: $bt"
if ! v=$("$bt/apksigner" verify --verbose --print-certs "$out" 2>&1); then
  echo "$v"; echo "::error::Falha na verificação da assinatura de $out"; exit 1
fi
echo "$v" | grep -E "Verified using|Signer #1 certificate" || echo "$v" | head -20
sha256sum "$out"
