# Implantação do servidor UNITECH Remote na VPS Hostinger

Data: 12/12/2026. VPS existente (`srv2220155.hstgr.cloud`, IP `189.24.32.140`), sem contratação
de novos serviços. Instalação nativa (systemd), sem Docker, Rust, compiladores ou banco externo.

## 1. Verificação prévia (antes da instalação)

| Item | Resultado |
|---|---|
| Plano / SO | KVM 1, Ubuntu 26.04.1 LTS (kernel 7.0.0-44), x86_64, 1 vCPU |
| Disco `/` | 48G, 38G usados, **10G livres (80%)**; inodes 2% |
| Memória | 3910 MB, 638 MB usados, 3271 MB disponíveis; swap 2 GB (16 MB em uso) |
| Carga | 0,08 / 0,02 / 0,01; uptime 9 dias |
| Serviços ativos relevantes | caddy, unitech-portal, unitech-homolog, unitech-backup (timer), fail2ban, monarx-agent, ssh |
| Portas em uso | TCP 22 (sshd), 80/443 (caddy), loopback: 2019 (caddy), 8091/8100 (python3), 65529/1721 (monarx), 53 (resolved), 323 (chrony) |
| Portas 21115–21119 | **livres** |
| Docker | não instalado |
| UFW | ativo; padrão: nega entrada; regras: 22/tcp LIMIT, 80/tcp e 443/tcp ALLOW (IPv4 e IPv6) |
| Firewall Hostinger | grupo `portal-unitech-22-80-443` (ID 414522) **ativo**, regras TCP 22/80/443, marcado "Alterações não aplicadas" |
| Medição externa (GitHub Actions) | TCP 22, 80, 443 abertas; 21115–21117 fechadas |
| Portal | `https://unitechmedical.com.br/` → 200; `https://homologacao.unitechmedical.com.br/` → 200 |
| Logs | `/var/log` 71 MB; journal 31,2 MB |

Observação (não relacionada ao UNITECH Remote): pelas métricas da Hostinger, o disco cresce
cerca de 0,5 GB/dia. Nada foi removido; recomenda-se investigar a origem.

## 2. Instalação

- Pacote: `UNITECH-Remote-Server-Linux-x86-64.tar.gz` da versão homologada v0.1.0-alpha
  (SHA-256 `1b81d8c1…2c7c58c9` conferido; `hbbs`, `hbbr`, `rustdesk-utils` conferidos).
  Escolha: binários estáticos compilados no GitHub Actions a partir do rustdesk-server 1.1.16
  (OSS) com a única modificação de não consultar `api.rustdesk.com`.
- Comando: `./install.sh 189.24.32.140`
- Instalado em `/opt/unitech-remote-server`; dados em `/var/lib/unitech-remote-server`
  (0700, usuário `unitech-remote`); configuração em `/etc/unitech-remote-server/server.env`.
- Serviços: `unitech-hbbs` e `unitech-hbbr` — ativos, início automático, reinício automático
  (`Restart=always`), `NoNewPrivileges`, `ProtectSystem=strict`, `ProtectHome`, `PrivateTmp`.
  O HBBR só inicia depois que a chave existe (mesma chave nos dois — conferido no log).
- Chave obrigatória (`-k _`). Chave privada 0600. **Backup** em `/root/unitech-remote-server-backup/`
  (0700, somente root). Recomendado copiar também para um local fora da VPS.
- Logs: journald (limites globais do sistema). Consultar: `journalctl -u unitech-hbbs -u unitech-hbbr`.

## 3. Depois da instalação

| Item | Resultado |
|---|---|
| Portas escutando | TCP 21115, 21116, 21117, 21118, 21119; UDP 21116 |
| `rustdesk-utils doctor` | 21115–21119 OK (21114 = API do Server Pro, não se aplica) |
| Consumo | hbbs ~8 MB RAM, hbbr ~2,8 MB RAM, CPU ~0% em repouso |
| Espaço | 13 MB (`/opt`) + 92 KB (dados) |
| Memória total usada | 638 MB → 656 MB |
| Portal e homologação | 200 e 200 (inalterados) |
| UFW | autorizado em 12/12/2026 18:07: `ufw allow 21115:21117/tcp` e `ufw allow 21116/udp` (IPv4/IPv6, com comentário "UNITECH Remote"); 21118/21119 fechadas; backup das regras anteriores em `/root/unitech-remote-server-backup/ufw-antes-*.txt`. Reversão: `ufw delete allow 21115:21117/tcp` e `ufw delete allow 21116/udp` |
| Firewall Hostinger | **inalterado**. Captura (tcpdump) durante teste externo: SYN chegam na porta 80, **nenhum** pacote chega em 21115–21117 → bloqueio na rede da Hostinger, antes do UFW |

## 4. Dados para configurar os clientes

| Campo | Valor |
|---|---|
| Servidor de ID | `189.24.32.140` |
| Servidor de Relay | `189.24.32.140` |
| Key | `t1L0IvJVzMLEHfffIPYt9cXApb+Y9SQVaX0krsKMsko=` |

(Verificação da transcrição: SHA-256 da chave começa com `a7e44745d1971042`.)

## 5. Operação, recuperação e rollback

```bash
systemctl status unitech-hbbs unitech-hbbr          # estado
systemctl restart unitech-hbbs unitech-hbbr         # reinício (apenas os serviços novos)
journalctl -u unitech-hbbs -n 100                   # logs
```

Recuperar a chave (ex.: após reinstalação):
`install -o unitech-remote -g unitech-remote -m 600 /root/unitech-remote-server-backup/id_ed25519 /var/lib/unitech-remote-server/`
(e o `.pub` com 644), depois `systemctl restart unitech-hbbs unitech-hbbr`.

Rollback completo (não afeta nenhum outro serviço):
```bash
cd /root/unitech-remote-install/UNITECH-Remote-Server-Linux-x86-64 && ./uninstall.sh
# opcional, remove também dados/usuário/config:
rm -rf /var/lib/unitech-remote-server /etc/unitech-remote-server && userdel unitech-remote
```
