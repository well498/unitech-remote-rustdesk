# Procedimento — testar a conexão entre dois computadores

Material: 1 computador Linux com o servidor (ver `MANUAL-INSTALACAO-SERVIDOR.md`) e dois
computadores Windows 10/11 na mesma rede: **A (técnico)** e **B (cliente)**.
Arquivos da página da versão: `UNITECH-Remote-Portable-x64.exe` e `UNITECH-Remote-Setup-x64.msi`
(**não assinados**: confira o SHA-256 e, no SmartScreen, use "Mais informações → Executar assim mesmo").

## 1. Servidor
1. No Linux: `./homologacao.sh <IP_DO_LINUX>` e anote a **Key** exibida.

## 2. Configurar os dois Windows
1. Abra o UNITECH Remote (portátil ou instalado).
2. Menu **⋮** ao lado do ID → **Configurações → Rede → Servidor de ID/Relay**:
   - Servidor de ID: `<IP_DO_LINUX>`
   - Servidor de Relay: `<IP_DO_LINUX>`
   - Key: a Key do passo 1
3. Confirme. Na parte inferior da tela principal deve aparecer **Pronto**.

## 3. Roteiro (marcar Aprovado/Reprovado em `HOMOLOGACAO.md`)

| # | Ação | Esperado |
|---|---|---|
| 1 | Em B, anotar **ID** e **senha** da tela principal | ID numérico e senha temporária visíveis |
| 2 | Em A, digitar o ID de B → **Conectar** → informar a senha | Tela de B aparece em A |
| 3 | Em B, Configurações → Segurança → "Aceitar sessões via clique"; repetir passo 2 sem senha | B mostra janela Aceitar/Recusar; **Aceitar** abre a sessão |
| 4 | Repetir e clicar **Recusar** em B | A recebe aviso de recusa |
| 5 | Em A, digitar no Bloco de Notas de B (incluir `ç`, acentos, `@`) | Texto correto em B |
| 6 | Mover o mouse, clicar, arrastar janela, rolar página | Movimentos reproduzidos |
| 7 | Em A, **Transferir arquivos** → enviar um arquivo de ~100 MB e baixar uma pasta | Arquivos íntegros (comparar `Get-FileHash`) |
| 8 | Fechar a aba da sessão em A | B deixa de mostrar a conexão ativa |
| 9 | Durante uma sessão, desconectar o cabo/Wi-Fi de B por 10 s e reconectar | A reconecta (automático ou "Tentar novamente") |
| 10 | Instalar o MSI em B, definir **senha permanente** (Configurações → Segurança), bloquear a tela (Win+L) | A conecta com a senha permanente sem ninguém em B, inclusive na tela de bloqueio |
| 11 | Reiniciar B e não fazer login | B aparece online (serviço `UNITECH-Remote` iniciado) e A consegue conectar |
| 12 | Conferir o ID de B após o reinício | Mesmo ID |
| 13 | Na sessão, ícone de escudo/cadeado na barra superior | Indica conexão criptografada |
| 14 | Em A, Configurações → Rede: trocar a Key por um valor errado e tentar conectar | Conexão recusada pelo servidor |
| 15 | Em A, conectar a B com `UNITECH-Remote.exe --connect <ID_B> --relay` | Sessão via relay (log `hbbr.log` mostra "got paired") |
| 16 | Desinstalar em B (Painel de Controle → Programas) | Serviço e pasta `C:\Program Files\UNITECH-Remote` removidos |

Registrar para cada item: data, versão, Windows (10/11 e build), resultado e observação.
