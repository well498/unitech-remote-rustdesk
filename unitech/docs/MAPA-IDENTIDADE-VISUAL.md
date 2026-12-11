# Mapa de identidade visual — RustDesk 1.5.4 → UNITECH Remote

Levantamento feito sobre o código original importado no commit `ba94b0a`, **sem nenhuma alteração aplicada**.
A aplicação da marca UNITECH BRASIL fica para a etapa 2, depois que a compilação original for validada no Windows.

## 1. Nome do aplicativo (núcleo)

| Arquivo | O que define | Observação |
|---|---|---|
| `libs/hbb_common/src/config.rs:71` | `APP_NAME = "RustDesk"` | Nome usado em pastas de configuração (`%APPDATA%\RustDesk`), serviço do Windows, logs, nome de pipe/IPC. Alterar = isolamento total de uma instalação RustDesk existente. |
| `libs/hbb_common/src/config.rs:57` | `ORG = "com.carriez"` | Organização (relevante em macOS/Android; baixo impacto no Windows). |
| `src/common.rs:2718` | `is_custom_client()` = `APP_NAME != "RustDesk"` | Ao trocar o nome, o cliente passa a se comportar como "cliente personalizado": **desativa a verificação de atualização no rustdesk.com** (`check_software_update`, linha 1069). Efeito desejado. |
| `src/common.rs:2518` | `load_custom_client()` | Mecanismo oficial de configuração de cliente personalizado (`custom.txt` assinado). Requer chave do RustDesk Server Pro → **não usaremos**. |

## 2. Servidor e chave padrão (pré-configuração do cliente)

| Arquivo | O que define |
|---|---|
| `libs/hbb_common/src/config.rs:116` | `RENDEZVOUS_SERVERS = ["rs-ny.rustdesk.com"]` → trocar pelo endereço do servidor UNITECH |
| `libs/hbb_common/src/config.rs:117` | `RS_PUB_KEY` → trocar pela chave pública gerada pelo `hbbs` do Mini PC (`id_ed25519.pub`) |
| `src/custom_server.rs` | Alternativa sem recompilar: renomear o executável `unitech-remote-host=SERVIDOR,key=CHAVE.exe` (útil para homologação) |

## 3. Executável Windows (metadados e ícones)

| Arquivo | O que define |
|---|---|
| `Cargo.toml:7, 263-264, 282` | `description`, `ProductName`, `FileDescription`, nome da biblioteca/pacote (winres) |
| `flutter/windows/runner/Runner.rc:93-98` | `FileDescription`, `ProductName`, CompanyName, Copyright do `rustdesk.exe` |
| `flutter/windows/runner/main.cpp:87` | `app_name = L"RustDesk"` (nome da janela/instância única) |
| `flutter/windows/runner/resources/app_icon.ico` | Ícone do executável |
| `flutter/windows/CMakeLists.txt` | `BINARY_NAME` (nome do `.exe`) |
| `res/icon.ico`, `res/tray-icon.ico` | Ícone geral e ícone da bandeja do sistema |
| `res/icon.png`, `res/32x32.png`, `res/64x64.png`, `res/128x128*.png`, `res/scalable.svg` | Ícones PNG/SVG (também fonte para `flutter_launcher_icons`, ver `flutter/pubspec.yaml:133`) |
| `res/logo.svg`, `res/logo-header.svg`, `res/design.svg`, `res/rustdesk-banner.svg` | Logotipos |
| `res/manifest.xml` | Manifesto do executável |

## 4. Interface (Flutter)

| Arquivo | O que define |
|---|---|
| `flutter/assets/icon.svg` | Logotipo exibido na interface |
| `data/flutter_assets/assets/{icon.ico,icon.png,logo.png,logo_light.png,logo_dark.png}` | Pontos de logotipo personalizado já previstos pelo RustDesk (ver `res/msi/preprocess.py:110-120`) — basta incluir os arquivos no pacote |
| `flutter/lib/common.dart` (tema `MyTheme`) | Cores principais (accent / button) |
| `flutter/lib/desktop/pages/desktop_setting_page.dart`, `flutter/lib/desktop/widgets/tabbar_widget.dart` | Textos literais "RustDesk" (Sobre, abas) |
| `src/lang/pt_BR.rs` | 27 ocorrências de "RustDesk" nas traduções em português do Brasil |
| `src/lang/en.rs`, `src/lang/template.rs` | Textos de referência |

## 5. Instaladores

| Arquivo | O que define |
|---|---|
| `res/msi/preprocess.py` (`--app-name`, padrão `RustDesk`) | Nome do produto no MSI, atalhos, entrada em "Aplicativos e recursos" |
| `res/msi/Package/` (WiX v4) | Fabricante, UpgradeCode, imagens do assistente |
| `libs/portable/` (`generate.py`) | EXE autoextraível (modo portátil + botão "Instalar") |

## 6. Links externos a revisar

| Arquivo | Conteúdo |
|---|---|
| `libs/hbb_common/src/config.rs:99-100` | `LINK_DOCS_HOME`, documentação em rustdesk.com |
| `src/common.rs:1186, 1320` | API de versão e console `admin.rustdesk.com` (inativos com cliente personalizado/servidor próprio) |
| `src/client.rs:133, 4504` | Ajuda Linux (não se aplica ao alvo Windows) |

## 7. Regras para a etapa 2 (aplicação da marca)

1. Trocar somente nome, ícones, logotipos, cores, textos e servidor padrão — sem tocar em protocolo, criptografia ou lógica de conexão.
2. Manter a menção ao RustDesk e o aviso AGPL-3.0 na tela "Sobre" e no repositório (obrigação de licença).
3. Fornecer o código-fonte correspondente de cada versão distribuída (o repositório público cumpre isso).
4. Artes necessárias da UNITECH BRASIL: logotipo em SVG (ou PNG ≥ 1024 px com fundo transparente), versões clara/escura, ícone quadrado e cores institucionais (HEX).
