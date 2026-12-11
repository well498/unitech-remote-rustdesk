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
