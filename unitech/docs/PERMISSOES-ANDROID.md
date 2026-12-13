# Permissões do aplicativo Android — UNITECH Remote Suporte

Auditoria feita em 13/12/2026 sobre o APK publicado na v0.1.3-alpha
(`UNITECH-Remote-Suporte-Android-arm64-TESTE.apk`, SHA-256 `0d6bafddd942…49336aeb0ead`), lido com androguard
(manifesto final, já com o que as bibliotecas acrescentam), e comparada com o manifesto do RustDesk
oficial (`rustdesk/rustdesk`, `flutter/android/app/src/main/AndroidManifest.xml`).

**Conclusão da comparação:** o manifesto da v0.1.3 era idêntico ao do RustDesk oficial (mesmas
permissões, mesmo serviço de acessibilidade, mesmo receptor de inicialização e mesmo link
`rustdesk://`). O RustDesk oficial é bloqueado pelo Play Protect pelo mesmo motivo quando baixado
por navegador ou gerenciador de arquivos no Brasil.

## Situação por permissão / componente

| Permissão ou componente | Para que serve | v0.1.3 | v0.1.4 (variante `suporte`) | Variante `controle` |
|---|---|---|---|---|
| `BIND_ACCESSIBILITY_SERVICE` (serviço `InputService`) | Técnico tocar e digitar no Android | Sim | **Removido** | Sim (somente Google Play / ADB) |
| `CAMERA` (vinha do plugin `qr_code_scanner`) | Ler QR de configuração de servidor | Sim | **Removida** (servidor é fixo e oculto; botão de QR retirado) | Removida |
| `RECEIVE_BOOT_COMPLETED` + `BootReceiver` exportado | Iniciar o compartilhamento de tela ao ligar o aparelho | Sim | **Removidos** (sessão só começa com o app aberto pelo usuário; o receptor aceitava uma ação de depuração vinda de qualquer app) | Removidos |
| Link `rustdesk://` | Abrir conexões a partir de páginas/links | Sim | **Removido** (colidia com o RustDesk oficial e permitia que páginas da web acionassem o app) | Removido |
| Tela `CaptureActivity` (leitor de QR) | — | Sim | **Removida** | Removida |
| `INTERNET`, `ACCESS_NETWORK_STATE` | Conexão com o servidor UNITECH e P2P/relay | Sim | Mantidas | Mantidas |
| `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PROJECTION`, `FOREGROUND_SERVICE_SPECIAL_USE` | Manter a sessão ativa com notificação visível | Sim | Mantidas | Mantidas |
| `FOREGROUND_SERVICE_MICROPHONE`, `RECORD_AUDIO` | Chat de voz (o Android pede autorização ao usuário) | Sim | Mantidas | Mantidas |
| `POST_NOTIFICATIONS` | Avisar de sessão ativa e pedidos de conexão | Sim | Mantida | Mantida |
| `WAKE_LOCK` | Não apagar a tela durante a sessão | Sim | Mantida | Mantida |
| `SYSTEM_ALERT_WINDOW` | Janela flutuante opcional que indica sessão ativa (acesso especial concedido pelo usuário) | Sim | Mantida (opcional, desativável) | Mantida |
| `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` | Opção "manter serviço em segundo plano" (pedido ao usuário) | Sim | Mantida (opcional) | Mantida |
| `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | Gerada pelo AndroidX para receptores internos | Sim | Mantida | Mantida |

Nenhuma variante declara `READ_SMS`, `RECEIVE_SMS` ou `BIND_NOTIFICATION_LISTENER_SERVICE`.

## Verificação automática
`unitech/ci/verificar-permissoes-apk.sh` roda em todo build e no teste do emulador (A0):
- reprova qualquer permissão fora da lista acima (uma biblioteca nova que traga permissão precisa
  ser avaliada antes);
- reprova SMS, ouvinte de notificações, câmera, inicialização automática e o link `rustdesk://`;
- exige que a variante `suporte` **não** tenha o serviço de acessibilidade e que a `controle` tenha.

## Bibliotecas e processo de compilação (auditoria)
- Código Java/Kotlin no APK: AndroidX, Flutter, protobuf-javalite, XXPermissions, androidsvg,
  rustls-platform-verifier, zxing (plugin de QR, sem tela nem permissão) e as classes do RustDesk.
  **Nenhum SDK de anúncio, análise, rastreamento ou relatório de falhas** (procurado: Firebase,
  Crashlytics, Facebook, AppsFlyer, Adjust, AdMob, Sentry, Bugsnag, OneSignal).
- Código nativo: `librustdesk.so` (motor do RustDesk compilado no próprio CI), `libflutter.so`,
  `libapp.so` (interface) e `libc++_shared.so` (NDK r28c). Sem bibliotecas nativas de terceiros
  baixadas prontas.
- Compilação: GitHub Actions com ações fixadas por hash, `flutter pub get --enforce-lockfile`,
  Rust e NDK com versões fixas; `debuggable` ausente (build release).
