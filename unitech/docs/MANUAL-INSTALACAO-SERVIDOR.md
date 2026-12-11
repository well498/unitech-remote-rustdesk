# Manual simplificado — Servidor UNITECH Remote (HBBS + HBBR)

O servidor tem duas partes: **HBBS** (registro de IDs e intermediação da conexão) e **HBBR**
(relay, usado quando os dois computadores não conseguem se ligar diretamente). Ambos exigem a
chave do servidor: clientes com outra chave são recusados.

## 1. Baixar

Na página da versão (GitHub → Releases → `v0.1.0-alpha`), baixe o pacote da arquitetura do
computador Linux:

| Computador | Pacote |
|---|---|
| PC/Mini PC Intel ou AMD (64 bits) | `UNITECH-Remote-Server-Linux-x86-64.tar.gz` |
| Mini PC ARM (Raspberry Pi 4/5 64 bits etc.) | `UNITECH-Remote-Server-Linux-arm64.tar.gz` |

Para saber a arquitetura: `uname -m` (`x86_64` ou `aarch64`).

```bash
tar xzf UNITECH-Remote-Server-Linux-x86-64.tar.gz
cd UNITECH-Remote-Server-Linux-x86-64
sha256sum -c SHA256SUMS.txt          # os três binários devem aparecer como "OK"
```

## 2A. Homologação rápida (qualquer PC Linux, sem instalar)

```bash
./homologacao.sh 192.168.0.50        # IP desta máquina na rede local
```

A tela mostra **Servidor de ID**, **Servidor de Relay** e **Key**. Deixe a janela aberta durante
os testes; `Ctrl+C` encerra. Chaves e logs ficam em `dados-homologacao/`.

## 2B. Instalação permanente (Mini PC)

```bash
sudo ./install.sh 192.168.0.50       # ou o nome DNS, ex.: remoto.suaempresa.com.br
```

Instala em `/opt/unitech-remote-server`, cria o usuário de sistema `unitech-remote`, ativa os
serviços `unitech-hbbs` e `unitech-hbbr` com início automático e mostra a **Key**.

Trocar depois o IP/DNS anunciado: edite `/etc/unitech-remote-server/server.env`
(`RELAY_HOST=...`) e rode `sudo systemctl restart unitech-hbbs`. A Key não muda.

## 3. Rede

| Porta | Protocolo | Para quê |
|---|---|---|
| 21115 | TCP | teste de NAT |
| 21116 | TCP e UDP | registro de ID e início de conexão |
| 21117 | TCP | relay |

- Firewall do Linux (se houver): `sudo ufw allow 21115:21117/tcp && sudo ufw allow 21116/udp`
- Acesso pela internet: redirecionar essas portas no roteador para o IP do servidor.

## 4. Conferir

```bash
systemctl status unitech-hbbs unitech-hbbr                         # instalação permanente
pip install protobuf grpcio-tools
python3 server_smoke_test.py <IP_DO_SERVIDOR> "<KEY>"              # deve terminar em 7/7
```

Use o IP de rede (não `127.0.0.1`: conexões locais na porta 21115 são tratadas como
comandos administrativos pelo HBBS).

## 5. Backup e remoção

- **Backup obrigatório**: `/var/lib/unitech-remote-server/id_ed25519` e `id_ed25519.pub`
  (na homologação rápida: `dados-homologacao/`). Sem eles, todos os clientes precisam receber uma
  nova Key.
- Reinstalar (`sudo ./install.sh ...` de novo) preserva chaves e IDs.
- Remover: `sudo ./uninstall.sh` (preserva chaves e IDs em `/var/lib/unitech-remote-server`).
