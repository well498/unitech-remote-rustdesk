# Auditoria de segurança — HBBS/HBBR na VPS (12/12/2026, somente leitura)

| Item | Situação encontrada | Avaliação |
|---|---|---|
| Portas públicas | 21115/tcp, 21116/tcp+udp, 21117/tcp (UFW e firewall Hostinger) | Somente as necessárias |
| 21118/21119 (WebSocket) | Escutam em todas as interfaces, **bloqueadas nos dois firewalls** (teste externo: fechadas) | OK; o rustdesk-server 1.1.16 não tem opção para desligá-las |
| 21114 (API web) | Não existe no servidor OSS | OK |
| Usuário dos serviços | `unitech-remote` dedicado, sem login | OK |
| Chave privada | `/var/lib/unitech-remote-server/id_ed25519` 0600, diretório 0700, dono `unitech-remote` | OK |
| Cópia da chave | `/root/unitech-remote-server-backup` 0700 (somente root) | OK |
| Chave obrigatória | `hbbs -k _` e `hbbr -k _`; cliente com chave errada recusado (testes 4 e 7, pela internet) | OK |
| Relay anunciado | `hbbs -r 189.24.32.140:21117` | Expõe o IP ao cliente na negociação do relay → trocar pelo subdomínio |
| Abuso de conexões | Nativos: bloqueio por IP de pedidos repetidos (`IP_BLOCKER`), `blocklist.txt`/`blacklist.txt`, limites de banda do relay (padrão: total 1 Gbit/s, por sessão 128 Mbit/s, velocidade 32 Mbit/s) | Aceitável; limite total pode ser reduzido para preservar a banda do Portal |
| Isolamento systemd | `NoNewPrivileges`, `ProtectSystem=strict`, `ProtectHome`, `PrivateTmp`, `ReadWritePaths` — nota `systemd-analyze security` 8.3 (EXPOSED) | Pode ser endurecido sem custo |
| Registros | journald 31 MB no total; sem erros/pânicos nas últimas 6 h | OK |
| Banco de IDs | `db_v2.sqlite3` 260 KB, dentro do diretório 0700 | OK |

## Mudanças propostas (dependem de autorização — produção)
1. **DNS**: registro `A remote → 189.24.32.140` (TTL 300) no domínio escolhido.
2. **hbbs**: trocar `-r 189.24.32.140:21117` por `-r remote.<domínio>:21117` e reiniciar só o
   `unitech-hbbs` (alguns segundos; IDs e chave preservados — ficam em
   `/var/lib/unitech-remote-server`).
3. **Endurecimento systemd** (arquivo extra `override.conf`, reversível apagando-o):
   `CapabilityBoundingSet=`, `AmbientCapabilities=`, `PrivateDevices=yes`, `ProtectKernelTunables=yes`,
   `ProtectKernelModules=yes`, `ProtectKernelLogs=yes`, `ProtectControlGroups=yes`,
   `ProtectClock=yes`, `ProtectHostname=yes`, `RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX`,
   `RestrictNamespaces=yes`, `RestrictRealtime=yes`, `RestrictSUIDSGID=yes`, `LockPersonality=yes`,
   `MemoryDenyWriteExecute=yes`, `SystemCallArchitectures=native`, `SystemCallFilter=@system-service`,
   `UMask=0077`, `MemoryMax=512M`, `TasksMax=512`.
4. **Limite de banda do relay** (opcional): `TOTAL_BANDWIDTH` para ~300 Mbit/s, para que sessões
   via relay não disputem toda a banda com o Portal.

Reversão: apagar os `override.conf`, `systemctl daemon-reload`, reiniciar os dois serviços; para o
relay, voltar o `-r` ao IP.
