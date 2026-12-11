# Gravar o servidor padrão no cliente (quando o Mini PC estiver definido)

Sem alterar código: defina as **variáveis do repositório** no GitHub
(Settings → Secrets and variables → Actions → aba *Variables*) e gere uma nova versão.

| Variável | Exemplo | Obrigatória |
|---|---|---|
| `UNITECH_ID_SERVER` | `remoto.unitechbrasil.com.br` ou `203.0.113.10` | sim |
| `UNITECH_RS_PUB_KEY` | conteúdo de `id_ed25519.pub` | sim |
| `UNITECH_RELAY_SERVER` | `remoto.unitechbrasil.com.br:21117` | não (o HBBS já informa o relay) |

Os valores entram como **padrão** (o usuário ainda pode trocar em Configurações → Rede) e não
incluem nenhuma chave privada. Sem as variáveis, o cliente sai sem servidor configurado e nunca
usa os servidores públicos do RustDesk.

Outras formas de configurar clientes já distribuídos:
- Interface: Configurações → Rede → Servidor de ID/Relay.
- Linha de comando (instalado, como administrador):
  `"C:\Program Files\UNITECH-Remote\UNITECH-Remote.exe" --option custom-rendezvous-server <SERVIDOR>`
  e `... --option key <KEY>`.
