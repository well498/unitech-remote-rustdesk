# Homologação — UNITECH Remote

Registro dos testes executados e do roteiro para os testes que exigem Windows real.
Nenhum ambiente de produção é usado.

## Etapa 2 — UNITECH Remote 0.1.0-alpha (marca oficial)

Legenda: **AUTO ✅** executado e aprovado em teste automatizado real (Windows Server 2022 do
GitHub Actions, MSI e EXE da versão, servidor HBBS/HBBR local com chave obrigatória);
**PARCIAL** parte automatizada, conclusão depende de teste manual; **MANUAL** ainda não
executado — depende de homologação em dois computadores (`TESTE-DOIS-COMPUTADORES.md`).
Nenhum teste manual foi declarado aprovado.

Execução de referência: [GitHub Actions #48875068534](https://github.com/well498/unitech-remote-rustdesk/actions/runs/48875068534) (commit `a2dfe96`).

| # | Teste obrigatório | Situação | Evidência |
|---|---|---|---|
| 1 | Inicialização da versão portátil | AUTO ✅ | processo ativo, tela principal com status "Pronto" (captura 01) |
| 2 | Instalação pelo MSI | AUTO ✅ | `msiexec /qn` código 0; metadados "UNITECH Remote / UNITECH BRASIL" |
| 3 | Geração automática do ID | AUTO ✅ | ID numérico gerado pelo serviço |
| 4 | Persistência do ID após reinicialização | PARCIAL | AUTO ✅ após reinício do **serviço**; reinício do **Windows** = MANUAL |
| 5 | Conexão por ID e senha | AUTO ✅ | sessão aberta com senha permanente (captura 03, escudo verde) |
| 6 | Aceitação manual de acesso | PARCIAL | janela "Aceitar/Cancelar" exibida (captura 07); clique = MANUAL |
| 7 | Recusa manual de acesso | MANUAL | — |
| 8 | Controle de teclado | MANUAL | — |
| 9 | Controle de mouse | MANUAL | — |
| 10 | Visualização da tela remota | AUTO ✅ | imagem da tela remota na sessão (captura 03) |
| 11 | Transferência de arquivos | PARCIAL | janela de arquivos local/remoto aberta (captura 06); cópia de arquivo = MANUAL |
| 12 | Encerramento da sessão | PARCIAL | sessão encerrada sem erro pelo roteiro; confirmação visual no outro lado = MANUAL |
| 13 | Reconexão após interrupção | MANUAL | — |
| 14 | Acesso não supervisionado previamente autorizado | PARCIAL | senha permanente aplicada e sessão aberta sem interação; tela de bloqueio = MANUAL |
| 15 | Inicialização como serviço Windows | AUTO ✅ | serviço `UNITECH-Remote`, LocalSystem, início automático, em execução |
| 16 | Conexão P2P | AUTO ✅ | sessão direta sem relay (mesma máquina); entre redes diferentes = MANUAL |
| 17 | Conexão utilizando Relay | MANUAL | não comprovado em máquina única (ver `PENDENCIAS.md` B2); HBBR aceita a chave correta e recusa a incorreta (teste de protocolo 8/8) |
| 18 | Recusa de chave de servidor incorreta | AUTO ✅ | HBBS: "invalid key"; cliente: "Chaves incompatíveis" (captura 08) |
| 19 | Desinstalação | AUTO ✅ | `msiexec /x` código 0; serviço e pasta removidos |
| 20 | Instalação e reinstalação do servidor | PARCIAL | `install.sh` (systemctl simulado), reinstalação e `uninstall.sh` aprovados no Linux; systemd real no Mini PC = MANUAL |

Outros resultados automatizados da mesma versão:

| Verificação | Resultado |
|---|---|
| Compilação Windows x64 (Flutter + Rust) e testes Rust do cliente (`cargo test --lib`) | ✅ 282/282 |
| `hbb_common` com DNS disponível (inclui os 2 testes da etapa 1) | ✅ 110/110 |
| Servidor Linux x86-64 e ARM64 (estático) + `cargo test` | ✅ |
| Teste de protocolo do servidor (Windows e Linux) | ✅ 8/8 |
| Verificação estática de independência (`unitech/ci/check_independence.py`) | ✅ |
| Auditoria de rede do cliente (DNS por processo + TCP) | ✅ sem destinos fora do servidor de homologação; único DNS: `servidor-nao-configurado.invalid` (marcador do cliente sem servidor padrão, nenhuma consulta a RustDesk ou terceiros) |
| Interface em português, marca oficial, botão "Transferir arquivos", status do servidor | ✅ capturas 01, 02 e 09 |

Capturas reais (Windows), versão reduzida: [`capturas/`](capturas/) neste repositório; originais em
resolução total em `UNITECH-Remote-Testes-Windows.zip` na página da versão.

| Captura | Conteúdo |
|---|---|
| [01](capturas/01-portatil-tela-principal.jpg) | Versão portátil: ID, senha de uso único, "Conectar", "Transferir arquivos", status "Pronto" |
| [02](capturas/02-instalado-tela-principal.jpg) | Versão instalada (serviço), marca oficial |
| [03](capturas/03-sessao-remota-conexao-direta.jpg) | Sessão remota aberta (tela remota, barra de sessão, escudo de criptografia) |
| [04](capturas/04-janela-conexao-controlado.jpg) | Lado controlado durante a sessão |
| [05](capturas/05-sessao-remota-via-relay.jpg) | Relay forçado em máquina única: sessão encerrada (limitação documentada) |
| [06](capturas/06-transferencia-de-arquivos.jpg) | Transferência de arquivos: computador local e remoto |
| [07](capturas/07-janela-de-autorizacao.jpg) | Janela de autorização (Aceitar/Cancelar) |
| [08](capturas/08-chave-de-servidor-incorreta.jpg) | Chave de servidor incorreta: "Chaves incompatíveis" |
| [09](capturas/09-tela-principal-final.jpg) | Tela principal após reinício do serviço (mesmo ID) |

Hashes SHA-256 dos executáveis testados (build #48875068534):

```
16c21030393f875a1eaa257e9b4fbceb2a3836e40d61e915dbf16fa7f6c966e8  UNITECH-Remote-Portable-x64.exe
9880f9eca3eba34c2544183cfde9fed9b12c3c124e5b1ecf3946ed025937f68c  UNITECH-Remote-Setup-x64.msi
```

## Etapa 1 — código original (sem modificações)

### Servidor rustdesk-server 1.1.16 — executado em 10/12/2026 (Linux x86_64, ambiente isolado)

| Teste | Resultado |
|---|---|
| `cargo build --release` (hbbs, hbbr, rustdesk-utils) | ✅ Aprovado — 6 min 40 s em 2 núcleos |
| `cargo test --release` (testes do projeto original) | ✅ 1/1 (`database::tests::test_insert`) |
| `rustdesk-utils doctor` — portas 21115–21119 | ✅ Todas respondendo (21114 é a API do Server Pro, não se aplica) |
| `unitech/tests/server_smoke_test.py` com `hbbs -k _` / `hbbr -k _` | ✅ 7/7 |

Verificações do teste de integração (protocolo real de rendezvous):

1. Registro de ID do dispositivo (`RegisterPeer`)
2. Registro da chave pública do dispositivo (`RegisterPk`)
3. Dispositivo aparece online (`OnlineRequest`, porta 21115)
4. Pedido de conexão com chave de servidor incorreta é recusado (`LICENSE_MISMATCH`)
5. Pedido com chave correta é encaminhado ao dispositivo
6. ID inexistente é informado (`ID_NOT_EXIST`)
7. Relay recusa chave incorreta

Observação: a porta 21115 aceita comandos administrativos em texto quando a conexão vem de
`127.0.0.1`; por isso o teste deve apontar para o IP de rede do servidor, não para localhost.

Como repetir no Mini PC (após `install.sh`):

```bash
pip install protobuf grpcio-tools
python3 unitech/tests/server_smoke_test.py <IP_DO_MINI_PC> "$(cat /var/lib/unitech-remote-server/id_ed25519.pub)"
```

### Cliente RustDesk 1.5.4

| Teste | Onde | Resultado |
|---|---|---|
| Testes da biblioteca central `hbb_common` (config, senha, criptografia, protocolo) | Linux | ✅ 108/110 — as 2 falhas (`test_nat64`, `test_test_if_valid_server`) exigem DNS externo, indisponível no ambiente isolado |
| Compilação Windows x64 (Flutter 3.24.5, Rust 1.75, vcpkg) | GitHub Actions `windows-2022`, execução 48682775351 | ✅ Aprovado — 1 h 07 min no total |
| `cargo test --release --lib` com as features de produção | idem | ✅ 280/280 |
| `rustdesk.exe --version` | idem | ✅ `1.5.4` |
| EXE autoextraível (portátil + instalação) | idem | ✅ `rustdesk-1.5.4-x86_64.exe` — SHA-256 `0F18797550E77EADDFA93E7F443829596A833A015C3DC5AE62D7B59F91AD6732` |
| Instalador MSI | idem | ✅ `rustdesk-1.5.4-x86_64.msi` — SHA-256 `855A09359E895C254BEE4031E86EC2DE9C086F29CBFBC34DF83B7F9407EE8195` |

Os executáveis desta etapa ainda têm nome e marca RustDesk (código original) e não são assinados.

### Kit de instalação do servidor

| Teste | Resultado |
|---|---|
| Workflow "Servidor Linux": `cargo test` + build estático musl x86_64 e ARM64 | ✅ Pacotes de 5,9 MB e 5,4 MB |
| `install.sh` (systemctl simulado) + serviços iniciados como o usuário `unitech-remote` com os mesmos argumentos das units | ✅ Chaves geradas, 7/7 no teste de integração |
| Reinstalação | ✅ Preserva chaves e banco de IDs |
| `uninstall.sh` | ✅ Remove binários e serviços, preserva dados |
| Pendente | Execução real com systemd no Mini PC |

## Roteiro manual em Windows 10 e 11 (máquinas de homologação)

Usar duas máquinas (A = técnico, B = cliente), ambas apontando para o servidor do Mini PC
(Configurações → Rede → Servidor de ID/Relay + Key).

| # | Requisito | Procedimento | Esperado |
|---|---|---|---|
| 1 | Conexão por ID e senha | Em A, digitar o ID de B e a senha exibida | Sessão abre |
| 2 | Autorização de acesso | Em B, modo "aceitar via clique" | B vê janela Aceitar/Recusar |
| 3 | Teclado e mouse | Digitar no Bloco de Notas de B, mover janelas | Entrada reproduzida corretamente (ABNT2) |
| 4 | Visualização de tela | Abrir vídeo/rolar páginas; testar 2 monitores | Imagem fluida, troca de monitor |
| 5 | Transferência de arquivos | Enviar e receber arquivo de 100 MB e pasta | Hash idêntico nos dois lados |
| 6 | Acesso não supervisionado | Instalar em B, definir senha permanente, bloquear sessão | A conecta sem ninguém em B, inclusive na tela de login |
| 7 | Início automático | Reiniciar B sem logar | B aparece online; serviço "RustDesk" em execução |
| 8 | Criptografia | Ícone de cadeado na sessão; conexão direta e via relay | Sessão marcada como segura nos dois casos |
| 9 | Instalador EXE/MSI | Instalar, atualizar, desinstalar | Sem resíduos de serviço |
| 10 | Portátil | Executar o EXE sem instalar | Funciona sem privilégios de administrador |
| 11 | Chave errada | Cliente com Key diferente | Conexão recusada |

## Etapa 0.1.1-alpha — servidor na VPS e chat de voz (12/12/2026)

### Infraestrutura (VPS Hostinger 189.24.32.140) — testes AUTOMATIZADOS pela internet
Execução `unitech-vps-check` 49033038575 (runner do GitHub, rede externa):

| Teste | Resultado |
|---|---|
| TCP 22, 80, 443 abertas (serviços existentes) | APROVADO |
| TCP 21115, 21116, 21117 abertas | APROVADO |
| TCP 21118, 21119 fechadas | APROVADO |
| 1. Registro de ID por UDP 21116 (protocolo real RustDesk) | APROVADO |
| 2. Registro da chave do dispositivo (UDP) | APROVADO |
| 3. Dispositivo online | APROVADO |
| 4. Chave incorreta recusada (HBBS) | APROVADO |
| 5. Pedido de conexão encaminhado ao dispositivo | APROVADO |
| 6. ID inexistente informado | APROVADO |
| 7. Chave incorreta recusada (HBBR) | APROVADO |
| 8. HBBR aceita a chave correta | APROVADO |
| 9. Sessão completa via HBBR, dados nos dois sentidos | APROVADO |
| Nova conexão SSH ao IP público (handshake) | APROVADO |
| Portal e homologação HTTP 200; caddy, ssh, unitech-portal, unitech-homolog, fail2ban ativos | APROVADO |

Firewalls (autorizados pelo responsável em 12/12/2026): UFW `21115:21117/tcp` e `21116/udp`;
grupo Hostinger `portal-unitech-22-80-443` (somente a VPS 2220155) com as mesmas duas regras
adicionadas (IDs 2918709 e 2918710), regras 22/80/443 e "Drop any" preservadas, sincronizado.
Reversão Hostinger: remover as regras 2918709/2918710 e "Aplicar alterações".

### Chat de voz — testes AUTOMATIZADOS (Windows, áudio virtual)
Ver `DIAGNOSTICO-AUDIO.md`. Linha de base (build sem a correção, execução 49031384790):
chamada iniciada/aceita APROVADO; aviso de microfone bloqueado **REPROVADO** (reproduz o
defeito); após permitir o microfone e reabrir o app: técnico→cliente APROVADO (tx 3161, rx 3146,
saída 3,02 M amostras), cliente→técnico APROVADO (enc 4996, rx 4996, saída 4,80 M amostras).

### Pendente de VALIDAÇÃO MANUAL (dois computadores físicos, redes diferentes)
Conexão pela internet, controle remoto, relay, chat de texto, transferência de arquivos e
**voz audível nos dois sentidos** (incluindo microfone desligado/ligado, encerrar/reiniciar
chamada e reconexão). Roteiro: `TESTE-DOIS-COMPUTADORES.md`.

## 0.1.2-alpha (12/12/2026) — servidor por nome, proteção das configurações, endurecimento
Build 49050488295; homologação e publicação 49055319881 (todos APROVADO, exceto T06/T17
INCONCLUSIVO em máquina única, como nas versões anteriores). Novos: C0 servidor embutido
`remote.unitechmedical.com.br`; C2 redirecionamento sem política de administrador recusado;
T18 chave errada (via política) recusada; A4–A7 chat de voz. Servidor pela internet 9/9 por nome e
por IP (compatível com 0.1.1-alpha) após cada etapa (DNS, relay por nome, endurecimento HBBR,
endurecimento HBBS). Pendente: teste físico em dois computadores (TESTE-FISICO-v0.1.1.md vale para
esta versão).

## 0.1.3-alpha (13/12/2026) — UNITECH Remote Suporte, Android, privilégios administrativos

### Servidor (VPS) — limites de banda aplicados (autorizados 12/12 23:45)
`TOTAL_BANDWIDTH=150`, `SINGLE_BANDWIDTH=20` (Mibit/s; confirmado no código: valor × 1024 × 1024 bit/s;
SINGLE vale para os dois sentidos da sessão). Aplicados em `30-limites-banda.conf`, somente HBBR
reiniciado, sem sessões ativas. Medição: 4 sessões → ~20 Mbit/s cada; 10 sessões → 153,8 Mbit/s no
total (limite efetivo); HBBR ≤ 10 % de CPU, 3 MB; Portal sem impacto; 9/9 pela internet.

### Windows — testes automatizados (build com o nome novo)
Homologação T01–T19, C0–C2, R1 APROVADO (T06/T17 INCONCLUSIVO em máquina única); chat de voz
A2–A7 APROVADO; atualização 0.1.2 → 0.1.3 U0–U8 APROVADO (uma única instalação "UNITECH Remote
Suporte", mesmo serviço, pasta, ID e configuração; atalhos renomeados sem sobras).
Privilégios administrativos P1–P4 (serviço LocalSystem automático, recuperação, captura com
SYSTEM na sessão, recuperação após falha mantendo o ID): na execução final.

### Android — testes automatizados no emulador (API 34, x86_64)
A1 instalação · A1b identificador `br.com.unitechbrasil.remotesuporte` · A2 abre e permanece ·
A3 português · A3b nome UNITECH Remote Suporte · A4 pedido de conexão chega pelo servidor
`remote.unitechmedical.com.br` com a chave correta (dispositivo simulado) · A5 servidor/relay/chave
ocultos · A6/A7 sem travamentos — APROVADOS (execução 49072728039). A5b opções avançadas ocultas:
na execução final.

### Pendente de validação física
Windows 10 e 11 (contas administradora e padrão): roteiro `TESTE-PRIVILEGIOS-ADMINISTRATIVOS.md`.
Android em celular real (Wi-Fi e 4G/5G) ↔ Windows: acesso, controle, arquivos, chat, voz nos dois
sentidos, receber acesso no Android (`TESTE-FISICO-v0.1.1.md` + LEIA-ME).
