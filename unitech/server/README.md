# Servidor UNITECH Remote — Mini PC Linux

Servidor próprio composto por:

- **hbbs** — servidor de ID/rendezvous (registro de IDs, troca de endereços, NAT traversal)
- **hbbr** — servidor de relay (encaminha a sessão quando a conexão direta não é possível)

Os dois rodam com `-k _`: só aceitam clientes configurados com a chave pública deste servidor.

## Requisitos

- Linux com systemd (Debian 12, Ubuntu 22.04/24.04 ou similar), x86_64 ou ARM64
- IP fixo na rede local (reserva DHCP ou IP estático)
- Para acesso pela internet: redirecionamento de portas no roteador e IP público fixo ou DNS dinâmico

## Portas

| Porta | Protocolo | Serviço | Uso |
|---|---|---|---|
| 21115 | TCP | hbbs | teste de tipo de NAT |
| 21116 | TCP **e** UDP | hbbs | registro de ID, heartbeat, hole punching |
| 21117 | TCP | hbbr | relay |
| 21118, 21119 | TCP | hbbs/hbbr | apenas cliente web (não utilizado) |

Exemplo com UFW (não é aplicado automaticamente pelo instalador):

```bash
sudo ufw allow 21115:21117/tcp
sudo ufw allow 21116/udp
```

## Instalação

1. Baixe o artefato `unitech-remote-server-<arquitetura>.tar.gz` do workflow
   **UNITECH Remote - Servidor Linux** (GitHub → Actions) e copie para o Mini PC.
2. Instale:

```bash
tar xzf unitech-remote-server-x86_64-unknown-linux-musl.tar.gz
cd unitech-remote-server-x86_64-unknown-linux-musl
sha256sum -c SHA256SUMS.txt
sudo ./install.sh 192.168.0.50     # IP local ou nome DNS pelo qual os clientes acessam o servidor
```

O script cria o usuário de sistema `unitech-remote`, instala em `/opt/unitech-remote-server`,
grava dados em `/var/lib/unitech-remote-server`, ativa `unitech-hbbs` e `unitech-hbbr` com início
automático e mostra a **chave pública** a ser configurada nos clientes.

## Operação

```bash
systemctl status unitech-hbbs unitech-hbbr
journalctl -u unitech-hbbs -f
/opt/unitech-remote-server/rustdesk-utils doctor 127.0.0.1    # diagnóstico
cat /var/lib/unitech-remote-server/id_ed25519.pub             # chave pública
```

## Backup (obrigatório)

Guarde em local seguro `/var/lib/unitech-remote-server/id_ed25519` e `id_ed25519.pub`.
Se a chave for perdida, todos os clientes precisarão ser reconfigurados. O arquivo
`db_v2.sqlite3` contém o cadastro de IDs.

## Configuração manual de um cliente (homologação)

Cliente → Configurações → Rede → Servidor de ID/Relay:

- **Servidor de ID:** endereço do Mini PC
- **Servidor de Relay:** endereço do Mini PC
- **Key:** conteúdo de `id_ed25519.pub`

Na etapa 2 esses valores serão gravados como padrão no cliente UNITECH Remote.

## Desinstalação

`sudo ./uninstall.sh` remove serviços e binários e preserva chaves e banco de dados.
