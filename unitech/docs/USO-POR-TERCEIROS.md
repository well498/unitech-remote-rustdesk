# Uso não autorizado da infraestrutura por clientes de terceiros (RustDesk Server OSS)

## Risco
A chave pública do servidor está em todo executável distribuído (Windows e Android) e pode ser
extraída. Com ela, qualquer cliente RustDesk consegue **registrar IDs e usar o relay** do nosso
servidor. Isso **não** dá acesso aos computadores dos nossos clientes (cada acesso exige ID + senha
ou aceite, com criptografia ponta a ponta), mas consome banda e CPU da VPS e pode prejudicar o
Portal. O servidor OSS não autentica usuários (isso é recurso do Server Pro, fora do escopo).

## Mecanismos do OSS já em uso
| Mecanismo | Situação |
|---|---|
| Chave obrigatória no HBBS e no HBBR (`-k _`) | Ativo — clientes sem a nossa chave são recusados (teste 4 e 7 pela internet) |
| Limites do relay: `TOTAL_BANDWIDTH=150`, `SINGLE_BANDWIDTH=20` (Mibit/s) | Ativo desde 13/12/2026 — abuso não ultrapassa ~157 Mbit/s no total |
| Bloqueio automático de IP por excesso de pedidos de conexão (`IP_BLOCKER` do HBBS) | Ativo (nativo) |
| WebSocket só local (`UNITECH_WS_LOCAL_ONLY=Y`) | No pacote 0.1.3; aplicação na VPS aguarda autorização |
| Limites do processo (512 MB, 512 tarefas, sem privilégios) | Ativo |

## Monitoramento e bloqueio (console local nativo — só aceita conexões de 127.0.0.1)
```
(printf u;  sleep 1) | nc 127.0.0.1 21117    # HBBR: sessões de relay ativas (tempo, volume, velocidade)
(printf pr; sleep 1) | nc 127.0.0.1 21115    # HBBS: últimos pedidos de conexão (data, IP de origem, ID)
(printf ib; sleep 1) | nc 127.0.0.1 21115    # HBBS: contagem de pedidos por IP (bloqueio automático)
(printf 'Ba 203.0.113.9'; sleep 1) | nc 127.0.0.1 21117   # HBBR: bloquear um IP já (até reiniciar)
(printf 'ba 203.0.113.9'; sleep 1) | nc 127.0.0.1 21117   # HBBR: limitar um IP a LIMIT_SPEED
```
Verificado na VPS em 13/12/2026: `pr` lista os pedidos com data, IP e ID; `u` vazio = nenhuma
sessão de relay ativa. O console só responde a conexões de 127.0.0.1.
```
Bloqueio permanente: uma linha por IP em `/var/lib/unitech-remote-server/blocklist.txt` (sem
conexão) ou `blacklist.txt` (velocidade reduzida), lidos ao iniciar o HBBR.

## Medidas adicionais possíveis (dependem de autorização, sem custo)
1. **Relatório diário automático** (timer systemd somente leitura) com o uso do relay e os IPs com
   mais pedidos, para identificar abuso cedo.
2. **Restringir as portas do UNITECH Remote a IPs do Brasil** no UFW (lista pública de faixas
   IPv4/IPv6 do Brasil, atualizada periodicamente). Reduz muito o uso por terceiros estrangeiros;
   desvantagem: técnico ou cliente fora do Brasil não conecta.
3. **`LIMIT_SPEED` menor que `SINGLE_BANDWIDTH`** (ex.: 8): hoje uma sessão que passa de 66 % do
   limite por 30 min é "rebaixada" para 32 Mibit/s, valor maior que o limite normal de 20.
4. **Troca da chave** se houver abuso comprovado: gera nova chave no servidor e exige nova versão
   dos aplicativos (Windows e Android) com a chave nova.
