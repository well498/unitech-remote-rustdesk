# Relatório de comunicações externas — UNITECH Remote 0.1.0-alpha

Levantamento feito de três formas:
1. **Auditoria do código** (todas as URLs, nomes de host, consultas DNS, STUN e chamadas HTTP do
   cliente Rust, da interface Flutter e do servidor).
2. **Medição do servidor** no Linux com `strace` (todas as chamadas `connect()`/`sendto()` do
   `hbbs` e do `hbbr` durante o teste de protocolo).
3. **Medição do cliente** no Windows (GitHub Actions): log de DNS do Windows filtrado pelos
   processos do UNITECH Remote e amostragem das conexões TCP desses processos durante instalação,
   sessões, transferência de arquivos e desinstalação (`unitech/ci/e2e-windows.ps1`).

## 1. Comunicações essenciais — somente infraestrutura UNITECH

| Destino | Porta | Função | Observação |
|---|---|---|---|
| Servidor de ID (HBBS) | TCP/UDP 21116 | registro do ID, presença, início da conexão | endereço configurado pelo usuário ou na compilação |
| Servidor de ID (HBBS) | TCP 21115 | teste de tipo de NAT | — |
| Servidor de Relay (HBBR) | TCP 21117 | relay da sessão | endereço informado pelo HBBS |
| Outro cliente UNITECH Remote | TCP/UDP (portas dinâmicas) | conexão direta P2P | entre os dois computadores, sem terceiros |
| Rede local | UDP 21119 (broadcast) | descoberta na LAN | só na rede local; painel "Descobertos" oculto |

Toda sessão é criptografada ponta a ponta pelo mecanismo original do RustDesk (troca de chaves
assinada; a chave pública do servidor valida a identidade do par). Nenhum mecanismo criptográfico
foi alterado.

## 2. Comunicações com terceiros encontradas no código original e situação no UNITECH Remote

| # | Comunicação original | Quando ocorria | Situação no UNITECH Remote |
|---|---|---|---|
| 1 | Servidores públicos RustDesk `rs-ny.rustdesk.com` + chave pública RustDesk | padrão sem servidor configurado | **Removido.** Padrão vem da compilação (`UNITECH_ID_SERVER`/`UNITECH_RS_PUB_KEY`); sem ele, o cliente fica "não configurado" (`servidor-nao-configurado.invalid`) |
| 2 | Verificação de atualização `api.rustdesk.com/version/latest` (cliente) | ao abrir | **Desativado** (cliente personalizado não consulta; atualização automática forçada para "N") |
| 3 | Download de atualização `github.com/rustdesk/rustdesk/releases` | atualização automática | **Desativado** (`allow-auto-update` = N) |
| 4 | API web `admin.rustdesk.com` (login, catálogo de endereços, grupos, heartbeat/sysinfo, auditoria) | quando não há servidor próprio | **Desativado** (`register-device` = N → nenhuma URL de API; catálogo e conta ocultos) |
| 5 | STUN públicos `stun.cloudflare.com`, `stun.l.google.com`, `stun.antisip.com`, `stun.nextcloud.com` — descoberta de IPv6 público | a cada teste de NAT | **Condicionado:** só ocorre se "IPv6 punch" for ativado (padrão desligado com servidor próprio) |
| 6 | Mesmos STUN como servidores ICE do WebRTC | só com WebRTC ativado | WebRTC fica **desligado por padrão** com servidor próprio (comportamento original) |
| 7 | DNS `*.nip.io` (tradução IPv4→IPv6 / NAT64) | cliente em rede só IPv6 falando com servidor IPv4 | **Mantido** (sem efeito em redes IPv4/dual-stack; documentado como residual) |
| 8 | `api.rustdesk.com` (servidor `hbbs`, consulta diária de versão) | diariamente | **Desativado** (reativável com `UNITECH_ALLOW_UPDATE_CHECK=Y`) |
| 9 | Links `rustdesk.com` (documentação, privacidade, site, "Powered by RustDesk") | **somente se o usuário clicar** | Mantidos como crédito ao projeto original |
| 10 | Telegram (`api.telegram.org`) | somente se o usuário configurar 2FA por Telegram | Recurso opcional do original, inativo por padrão |

**Telemetria:** o cliente RustDesk de código aberto não possui telemetria própria. O único envio
periódico de informações do sistema é o heartbeat/sysinfo para a API web (item 4), desativado.

## 3. Resultados das medições

### Servidor (Linux, `strace`, 11/12/2026)
- `hbbs` e `hbbr`: **nenhuma conexão de saída** (`connect()`) para fora da máquina. Os únicos
  envios foram respostas aos clientes do teste e o autoteste do HBBS em `127.0.0.1:21116`.
- Teste de protocolo: aprovado (7/7 na versão da época; hoje 8 verificações).

### Cliente (Windows, GitHub Actions)
Ver `HOMOLOGACAO.md` (itens R1 e R2) e os arquivos `auditoria-dns.csv` / `auditoria-tcp.txt` em
`UNITECH-Remote-Testes-Windows.zip`.

## 4. Resolução de nomes (DNS)
- O cliente resolve apenas o nome do servidor UNITECH configurado (se for um nome e não um IP)
  e, no caso residual do item 7, `*.nip.io`.
- O servidor resolve apenas o endereço passado em `-r` (relay), se for um nome.

## 5. Dependências externas durante a execução
Nenhuma além do servidor UNITECH. O aplicativo não baixa componentes, fontes ou atualizações
durante o uso. (Durante a **compilação** no GitHub Actions são baixados Flutter, Rust, vcpkg,
engine Flutter do RustDesk e o driver de monitor virtual, todos com versão/hash fixados.)
