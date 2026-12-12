# UNITECH Remote 0.1.1-alpha — teste físico pela internet e chat de voz

Dois computadores Windows 10/11, **em redes diferentes** (ex.: um na empresa e outro em casa ou
no roteador do celular):
- **A = técnico** (quem acessa)
- **B = cliente** (quem é acessado)

Cada um precisa de microfone e alto-falante/fone. Use fone em pelo menos um lado, para o som não
voltar no microfone.

## 1. Preparar (5 min)
1. Baixe o `UNITECH-Remote-Setup-x64.msi` da página da versão e confira o SHA-256.
2. **B:** instale o MSI. **A:** pode usar o MSI ou o `UNITECH-Remote-Portable-x64.exe`.
   - O Windows pode avisar que o programa não é assinado: "Mais informações" → "Executar assim mesmo".
3. Nos dois: Configurações do Windows → Privacidade e segurança → **Microfone**, deixe ativados
   "Acesso ao microfone" e "Permitir que aplicativos da área de trabalho acessem o microfone".
4. Abra o UNITECH Remote nos dois. **Não configure servidor**: em poucos segundos a parte de baixo
   deve mostrar **Pronto**.

## 2. Roteiro (anote Aprovado/Reprovado em cada linha)

| # | O que fazer | O que deve acontecer |
|---|---|---|
| 1 | Em A, digite o ID de B → Conectar → senha de B | A vê a tela de B |
| 2 | Em A, mexa o mouse e digite no Bloco de Notas de B | B reproduz mouse e teclado |
| 3 | Em A: barra superior → Chat → mensagem; B responde | Mensagens aparecem nos dois |
| 4 | Em A: Chat → **Chamada de voz**; em B: **Aceitar** | Chamada ativa nos dois |
| 5 | **A fala** uma frase | **B ouve** a voz de A |
| 6 | **B fala** uma frase | **A ouve** a voz de B |
| 7 | A e B falam ao mesmo tempo | Os dois ouvem o outro |
| 8 | Em A, silenciar o microfone (botão de microfone da sessão); A fala | B não ouve |
| 9 | A volta o microfone; A fala | B volta a ouvir |
| 10 | Repetir 8 e 9 com o microfone de B | A deixa de ouvir e volta a ouvir B |
| 11 | Durante a chamada, A move o mouse e abre uma pasta em B | Controle continua funcionando |
| 12 | Durante a chamada, A envia um arquivo para B (Transferir arquivos) | Arquivo chega; voz continua |
| 13 | Encerrar a chamada e iniciar de novo (passo 4) | Voz volta nos dois sentidos |
| 14 | Fechar a sessão em A, conectar de novo e refazer 5 e 6 | Voz nos dois sentidos |
| 15 | Em A, Configurações → Rede: Key errada → conectar | Conexão recusada |
| 16 | Desligar o Wi-Fi de B por 10 s e religar | A reconecta |

Se aparecer **"Microfone bloqueado"**, siga o aviso (passo 3 da preparação), feche e abra o
UNITECH Remote e repita.

## 3. Se algo falhar
Envie os arquivos de registro dos **dois** computadores. Eles não contêm áudio, só contadores
(`[audio-diag]`):
- Técnico: `%APPDATA%\UNITECH-Remote\log\`
- Cliente instalado: `C:\Windows\System32\config\systemprofile\AppData\Roaming\UNITECH-Remote\log\`
