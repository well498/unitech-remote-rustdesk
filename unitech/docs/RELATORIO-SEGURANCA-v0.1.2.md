# UNITECH Remote 0.1.2-alpha — relatório de segurança (12/12/2026)

## 1. Servidor (VPS 189.24.32.140, `remote.unitechmedical.com.br`)

### Alterações aplicadas (autorizadas em 12/12/2026 20:59)
| # | Alteração | Reversão |
|---|---|---|
| 1 | DNS: `A remote.unitechmedical.com.br → 189.24.32.140`, TTL 300 (demais 6 registros inalterados) | Apagar o registro `remote` |
| 2 | HBBS anuncia o relay por nome: `RELAY_HOST=remote.unitechmedical.com.br` em `/etc/unitech-remote-server/server.env`; somente `unitech-hbbs` reiniciado | Voltar `RELAY_HOST=189.24.32.140` (cópia em `/root/unitech-remote-server-backup/antes-dominio-*/server.env`) e reiniciar `unitech-hbbs` |
| 3 | Endurecimento systemd em `/etc/systemd/system/unitech-hbb{s,r}.service.d/20-hardening.conf`, aplicado primeiro no HBBR, testado, depois no HBBS | Apagar os dois `20-hardening.conf`, `systemctl daemon-reload`, reiniciar os dois serviços |

Preservados: chave privada/pública (SHA-256 da pública `a7e44745…0515`, igual à da instalação),
banco `db_v2.sqlite3` e IDs, regras dos firewalls, VPS sem reinício. Cópia completa anterior:
`/root/unitech-remote-server-backup/antes-dominio-202612122101/` (unidades, `server.env`, dados,
relatórios de isolamento antes/depois).

### Isolamento antes e depois (verificado no processo em execução, não só pela nota)
| Item | Antes | Depois |
|---|---|---|
| Usuário | `unitech-remote` (uid 993, sem login) | igual |
| Capacidades efetivas / limite | nenhuma efetiva; limite completo | nenhuma / **limite vazio** (`CapBnd 0`) |
| NoNewPrivs | sim | sim |
| Filtro de chamadas de sistema (seccomp) | não | **sim** (`@system-service`, sem `@privileged`/`@resources`) |
| Dispositivos, módulos, logs do kernel, relógio, cgroups, hostname | acessíveis | **protegidos** |
| Famílias de rede | todas | IPv4, IPv6, Unix, netlink |
| Namespaces, realtime, SUID, W^X | permitidos | **bloqueados** |
| Memória / tarefas | sem limite | **512 MB / 512** |
| Sistema de arquivos | somente leitura exceto `/var/lib/unitech-remote-server`; `/home` e `/root` ocultos | igual + `UMask 0077`, `/proc` restrito |
| Nota `systemd-analyze security` | 8.3 EXPOSED | 1.3 OK (indicativo apenas) |

### Arquivos e diretórios
`/var/lib/unitech-remote-server` 0700; `id_ed25519` 0600 (somente o serviço); cópia de segurança em
`/root/unitech-remote-server-backup` 0700 (somente root); binários em `/opt` de root, sem escrita
para o serviço.

### Exposição de rede e abuso
- Abertas: 21115/tcp, 21116/tcp+udp, 21117/tcp. 21118/21119 escutam localmente mas estão
  **bloqueadas** nos dois firewalls (teste externo).
- Chave obrigatória no HBBS e no HBBR (`-k _`): clientes com chave errada são recusados.
- Proteções nativas: bloqueio de IP por excesso de pedidos (`IP_BLOCKER`), listas
  `blocklist.txt`/`blacklist.txt`, limites de banda do relay.
- Registros: journald com limite de 1 GB, retenção de 7 dias, compressão; ~57 linhas/h do HBBS.

### Uso por clientes de terceiros (risco avaliado separadamente)
A chave pública **não autentica usuários**: ela está em todo executável distribuído e pode ser
extraída. Qualquer cliente RustDesk com essa chave consegue **usar** o nosso HBBS/HBBR (registrar
um ID, usar o relay). Isso **não** dá acesso aos computadores dos nossos clientes — cada acesso
exige ID + senha ou aceite no computador e é criptografado ponta a ponta —, mas pode consumir
banda/CPU da VPS. O servidor OSS não tem autenticação de usuários (recurso do Server Pro, fora do
escopo). Mitigações disponíveis: monitorar sessões de relay (`journalctl -u unitech-hbbr`),
limites de banda (proposta abaixo), bloquear IPs abusivos em `blocklist.txt`.

### Medição de capacidade (antes de propor limite de banda)
- Portal, semana de 06–12/12 (métricas Hostinger): pico horário médio 0,54 Mbit/s; 1,69 GB/semana;
  CPU média 4 %, pico 45 %.
- Teste controlado de 20 s, 4 sessões simultâneas pelo relay real: **230 Mbit/s** úteis
  (55–60 Mbit/s por sessão); placa da VPS 250–350 Mbit/s em cada sentido; CPU ocioso ≥ 67 %
  (HBBR ~10 %); **Portal sem impacto** (mediana 447 ms antes, 423 ms durante, 0 falhas).
- Proposta (não aplicada, aguarda autorização): `TOTAL_BANDWIDTH=150` Mbit/s e
  `SINGLE_BANDWIDTH=20` Mbit/s por sessão (acesso remoto típico usa 1–8 Mbit/s), preservando
  ≥ 100 Mbit/s para o Portal mesmo em abuso. Reversão: remover as variáveis e reiniciar o HBBR.

### Vulnerabilidades conhecidas das dependências (cargo-audit, base RustSec)
Herdadas do RustDesk 1.5.4 / rustdesk-server 1.1.16. Servidor: 51 avisos no `Cargo.lock`; cliente: 39.
- **Corrigidas nesta versão (servidor, só versões de correção):** `protobuf` 3.7.2
  (RUSTSEC-2024-0437, travamento por recursão em mensagem de rede) e `bytes` 1.11.1
  (RUSTSEC-2026-0007).
- **Não alcançáveis pela rede no nosso uso:** `tungstenite`/`axum` (WebSocket 21118/21119 e API
  bloqueados/inexistentes), `openssl`/`rustls`/`webpki` (cliente HTTPS usado só na verificação de
  atualização, desativada), `sqlx`/`libsqlite3-sys` (banco local).
- **Pendentes para atualização com o RustDesk original:** no cliente, `ringbuf` 0.3.3
  (RUSTSEC-2026-0293), `quinn-proto`, `curve25519-dalek` (backend AVX-512), `crossbeam-channel`,
  `quick-xml`. Atualizá-las isoladamente mexe no motor de conexão/áudio; recomenda-se acompanhar a
  próxima versão do RustDesk.

## 2. Aplicativo (Windows)
- Endereço do servidor fora da interface; aba Rede oculta (opções nativas
  `hide-network-settings`, `hide-server-settings`, `hide-proxy-settings`).
- Servidor travado (`OVERWRITE_SETTINGS`): configuração do usuário, `--option`, `--config`,
  importação, link de configuração e nome do executável não redirecionam. `*.rustdesk.com` e
  servidores sem chave recusados.
- Alteração somente por administrador: `HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote`
  (`IdServer`, `Key`, `RelayServer`, `ProxyUrl`, `ProxyUsername`, `ProxyPassword`). A ACL padrão do
  Windows só permite escrita a Administradores/SYSTEM; usuários comuns podem **ler** (não guardar
  senhas sensíveis de proxy ali).
- Usuário mantém: aceitar/recusar conexões, permissões, encerrar sessão, idioma, áudio, exibição;
  aba Segurança protegida pelo desbloqueio nativo com elevação.
- Status: "Conectado à rede UNITECH".
- Sem senhas, credenciais ou chave privada no executável (apenas o nome do servidor e a chave pública).

## 3. Procedimento de recuperação
1. **Servidor não responde:** `systemctl status unitech-hbbs unitech-hbbr`;
   `journalctl -u unitech-hbbs -n 50`. Se o endurecimento for a causa: apagar os
   `20-hardening.conf`, `systemctl daemon-reload`, `systemctl restart unitech-hbbs unitech-hbbr`.
2. **Chave ou banco danificados:** parar os serviços, copiar `id_ed25519`, `id_ed25519.pub` e
   `db_v2.sqlite3*` de `/root/unitech-remote-server-backup/antes-dominio-*/dados/` para
   `/var/lib/unitech-remote-server/` (dono `unitech-remote`, chave 0600) e iniciar os serviços.
   A chave **precisa** ser a mesma, senão todos os clientes deixam de conectar.
3. **DNS:** se o nome falhar, clientes 0.1.1-alpha (por IP) continuam funcionando; clientes
   0.1.2-alpha precisam do nome — conferir o registro `remote` no painel da Hostinger.
4. **Firewall:** regras UNITECH: UFW `21115:21117/tcp`, `21116/udp`; grupo Hostinger IDs
   2918709/2918710. Remover somente essas para desativar o serviço sem afetar o Portal.
5. **Sem SSH:** Console web do hPanel ou modo de recuperação da Hostinger.
