# Homologação — UNITECH Remote

Registro dos testes executados e do roteiro para os testes que exigem Windows real.
Nenhum ambiente de produção é usado.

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
| Testes da biblioteca central `hbb_common` (config, senha, criptografia) | Linux | ver relatório da etapa 1 |
| Compilação Windows x64 + `cargo test --lib` + EXE/MSI | GitHub Actions `windows-2022` | ver execução do workflow |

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
