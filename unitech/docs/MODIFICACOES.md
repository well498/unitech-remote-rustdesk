# Modificações em relação ao código original (AGPL-3.0 §5a)

Base: RustDesk 1.5.4 (`244a2dc`) e rustdesk-server 1.1.16 (`73523b3`), importados sem alteração
no commit `ba94b0a`. Todas as modificações abaixo são da **UNITECH BRASIL**, a partir de
**10/12/2026**. Histórico completo: `git log ba94b0a..` neste repositório.

Nenhuma modificação altera protocolo, criptografia, autenticação, captura de tela ou controle de
entrada. As mudanças de comportamento usam os mapas de configuração de "cliente personalizado"
que o próprio RustDesk oferece (`DEFAULT_SETTINGS`, `BUILTIN_SETTINGS`, etc.).

## Versão 0.1.0-alpha (11/12/2026)

| Arquivo | Modificação | Motivo |
|---|---|---|
| `libs/hbb_common/src/config.rs` | `APP_NAME` = `UNITECH-Remote`; `RENDEZVOUS_SERVERS`/`RS_PUB_KEY` vindos de variáveis de build (`UNITECH_ID_SERVER`, `UNITECH_RS_PUB_KEY`) em vez dos servidores públicos do RustDesk | Nome do produto/serviço; independência da infraestrutura RustDesk |
| `src/unitech.rs` (novo) | Padrões: servidor/chave opcionais, idioma pt-BR, sem API web, sem atualização automática, painéis avançados ocultos | Interface simples e independência |
| `src/common.rs` | Chamada `apply_builtin_config()` em `load_custom_client()`; sondagem IPv6 por STUN público só quando o "IPv6 punch" está ativo | Aplicar padrões; evitar consultas a servidores STUN de terceiros |
| `src/lib.rs` | Declaração do módulo `unitech` | — |
| `Cargo.toml`, `libs/portable/Cargo.toml`, `flutter/windows/runner/Runner.rc` | Metadados dos executáveis (produto, empresa, descrição, copyright com crédito ao RustDesk) | Identidade |
| `flutter/lib/unitech.dart` (novo) | Constantes do produto (nome, versão, URL do código-fonte) | — |
| `flutter/lib/common.dart` | Cores principais (paleta oficial UNITECH) | Identidade |
| `flutter/lib/desktop/pages/connection_page.dart` | Botão "Transferir arquivos" ao lado de "Conectar"; menu "mais" (câmera, terminal, túnel TCP) oculto | Interface simples |
| `flutter/lib/desktop/pages/desktop_setting_page.dart` | "Sobre": versão UNITECH, aviso de modificação, licença e link do código-fonte | AGPL §13 |
| `res/*.ico`, `res/*.png`, `res/scalable.svg`, `flutter/assets/icon.*`, `flutter/assets/logo*.png`, `flutter/windows/runner/resources/app_icon.ico`, `res/msi/Package/Resources/*.bmp` | Marca oficial UNITECH BRASIL (gerada por `unitech/branding/gerar_marca.py` a partir de `unitech/branding/oficial/`) | Identidade |
| `server/src/common.rs` | Consulta diária a `api.rustdesk.com` desativada (reativável com `UNITECH_ALLOW_UPDATE_CHECK=Y`) | Independência |
| `.github/workflows/*` | Workflows UNITECH; originais movidos para `.github/upstream-workflows/` | Build próprio |
| Instalador MSI | Gerado com `--app-name UNITECH-Remote -m "UNITECH BRASIL"`; `License.rtf` substituído pelo aviso AGPL (`unitech/legal/License.rtf`) no lugar da política de privacidade do site rustdesk.com | Identidade e licença |

## Versão 0.1.1-alpha (12/12/2026) — correção do chat de voz e servidor padrão

| Arquivo | Modificação | Motivo |
|---|---|---|
| `src/unitech_audio_diag.rs` (novo) | Contadores de diagnóstico do áudio por processo (captura, nível em dBFS, codificação, envio, recepção, decodificação, saída, erros), uma linha `[audio-diag]` a cada 5 s; registra uma vez quando o Windows nega o microfone. Nenhum conteúdo de áudio é guardado | Comprovar cada etapa do áudio (ver `DIAGNOSTICO-AUDIO.md`) |
| `src/server/audio_service.rs` | Ganchos de contagem na captura/codificação; erros de abertura da captura repassados ao diagnóstico | Evidência |
| `src/client.rs`, `src/client/io_loop.rs` | Ganchos de contagem; novo aviso **"Microfone bloqueado"** ao técnico quando o Windows nega o microfone durante a chamada | Causa raiz do chat de voz mudo |
| `src/server/connection.rs` | Gancho de contagem; quando o microfone do **cliente** é negado durante a chamada, o técnico recebe aviso com a solução | Mesmo defeito do lado do cliente (ex.: versão portátil) |
| `src/client/audio_playback.rs` | Gancho de contagem na saída | Evidência |
| `unitech/config/servidor-padrao.env` (novo) | Servidor padrão (VPS 189.24.32.140) e **chave pública** usados no build quando não há variáveis do repositório | Clientes conectam sem configuração manual |
| `.github/workflows/unitech-windows.yml` | Lê o servidor padrão do arquivo acima; teste automático de áudio com cabo virtual | Build e homologação |
| `unitech/ci/e2e-audio-windows.ps1` (novo) | Teste automatizado da chamada de voz (privacidade negada → aviso; permitida → contadores nos dois sentidos) | Regressão |

## Versão 0.1.3-alpha (13/12/2026) — UNITECH Remote Suporte e Android

| Arquivo | Modificação | Motivo |
|---|---|---|
| `src/unitech.rs` | `PRODUCT_NAME = "UNITECH Remote Suporte"` (nome exibido); `APP_NAME` interno inalterado | Nome comercial sem quebrar serviço, pastas, IDs, chaves e atualização |
| `src/lang.rs`, `src/flutter.rs`, `src/tray.rs` | Textos traduzidos, título da janela e dica da bandeja usam o nome exibido | Identidade |
| `flutter/lib/common.dart`, `main.dart`, `mobile/pages/home_page.dart`, `mobile/pages/settings_page.dart`, `unitech.dart` | Títulos e "Sobre" com o nome novo; aviso AGPL e link do código-fonte no "Sobre" do Android | Identidade e AGPL |
| `res/msi/preprocess.py`, `res/msi/Package/Package.wxs`, `Components/RustDesk.wxs` | `--display-name`: nome em Programas e Recursos e atalhos; executável, pastas, registro e UpgradeCode continuam com o nome interno; impressora usa o nome interno | Atualização sem duplicação |
| `Cargo.toml`, `libs/portable/Cargo.toml`, `flutter/windows/runner/Runner.rc` | Metadados "UNITECH Remote Suporte" | Identidade |
| `flutter/android/**` | Identificador `br.com.unitechbrasil.remotesuporte`, nome, textos em português, ícones oficiais | Aplicativo Android próprio |
| `server/src/common.rs`, `rendezvous_server.rs`, `relay_server.rs` | `UNITECH_WS_LOCAL_ONLY=Y`: portas WebSocket só em 127.0.0.1 | Mitigação RUSTSEC-2023-0065 |
| `server/Cargo.lock` | serde_json 1.0.157 | RUSTSEC-2026-0650 |
| `.github/workflows/unitech-android.yml`, `unitech/ci/assinar-apk.sh`, `unitech/ci/e2e-android.sh`, `unitech/tests/fake_peer.py` | Build, assinatura por Secrets e testes Android | Distribuição Android |
| `unitech/ci/e2e-upgrade-windows.ps1` | Teste de atualização 0.1.2 → 0.1.3 | Garantir ausência de duplicação |
