# Teste físico — Windows 7 SP1 / 8.1 / 10 com o lançador único (candidato interno)

Arquivo: `UNITECH-Remote-Suporte.exe` (um só arquivo, portátil, instalação opcional).
Origem: artefato `UNITECH-Remote-Suporte-lancador-unico-CANDIDATO-INTERNO` da execução
[52213436042](https://github.com/well498/unitech-remote-rustdesk/actions/runs/52213436042)
(branch `feat/legacy-windows-x86`). SHA-256:
`3be2e2ee00dfd87ec44b1f116460990488c4905163fa1c3f4226a71f67849c1c`. Não é release; não distribuir a clientes.

## O que o lançador faz
| Sistema | Motor escolhido | Situação |
|---|---|---|
| Windows 10/11 x64 | Moderno x64 (mesmo da 0.1.5-alpha) | Testado no CI; testes físicos da linha 0.1.x |
| Windows 7 SP1, 8.1 (x86 e x64) e Windows 10 x86 | Legado x86 (Sciter) | Motor testado no CI em Windows Server 2022 (32 bits sobre 64); **falta máquina real** |
| Windows 11 ARM64 | Moderno x64 por emulação (ARM64 nativo previsto) | Testado no CI em Windows 11 ARM64 real: portátil e instalação |
| Windows XP / Vista | Motor XP (experimental) | Sem imports ausentes no relatório; nunca executado em XP/Vista real |

Para forçar o outro motor numa máquina (diagnóstico): definir a variável de ambiente
`UNITECH_REMOTE_ENGINE=x86` (ou `x64`) antes de abrir.

## Onde testar
Máquina de teste ou VM (VirtualBox) com Windows 7 SP1 x86. **Não usar equipamento clínico em
atendimento.** Depois, repetir em Windows 7 x64, 8.1 x86/x64 e 10 x86/x64.

## Roteiro (anotar OK/falha e fotografar erros)
| # | Passo | Esperado |
|---|---|---|
| W1 | Copiar o arquivo e abrir com dois cliques | Abre a janela "UNITECH Remote Suporte" com ID e senha. Se aparecer erro de DLL ou "não é um aplicativo Win32 válido", fotografar |
| W2 | Aguardar 1 minuto | ID numérico aparece e o status fica "Pronto" (conectado ao servidor UNITECH) |
| W3 | De um PC técnico (Windows 10/11 com a 0.1.4/0.1.5), conectar no ID com a senha mostrada | Tela do Windows 7 aparece; mouse e teclado funcionam |
| W4 | Abrir uma janela de administrador (UAC) no Windows 7 durante a sessão | Anotar se a imagem continua (no modo portátil pode pedir a instalação) |
| W5 | Transferir um arquivo nos dois sentidos; copiar e colar texto | Funciona |
| W6 | Chat de texto e chat de voz | Funciona (voz: anotar se é audível nos dois sentidos) |
| W7 | Na janela, clicar em instalar (faixa colorida) e aceitar o UAC | Instala; serviço "UNITECH-Remote" em execução; o ID continua o mesmo |
| W8 | Reiniciar o Windows 7 e, sem fazer login, conectar pelo técnico | Tela de login aparece e aceita a senha |
| W9 | Bloquear a tela (Win+L) e conectar | Funciona |
| W10 | Desinstalar pelo Painel de Controle | Remove serviço e pasta |

Registros para enviar em caso de falha: `%APPDATA%\UNITECH-Remote\log` e, se instalado,
`C:\Windows\ServiceProfiles\LocalService\AppData\Roaming\UNITECH-Remote\log`.

## Teste no Windows XP / Vista (VMs do laboratório)
O lançador agora carrega o motor XP (experimental). Usar a VM em rede isolada do laboratório, sem
exposição direta à internet. Abrir o mesmo `UNITECH-Remote-Suporte.exe` na VM Windows XP SP3 e anotar:

| Nº | Verificação | Resultado esperado |
|---|---|---|
| X1 | O arquivo abre | Sem "não é um aplicativo Win32 válido" e sem "ponto de entrada não encontrado" |
| X2 | Janela principal | "UNITECH Remote Suporte" com ID |
| X3 | Estado do servidor | "Pronto" (depende de a VM alcançar remote.unitechmedical.com.br) |
| X4 | Técnico moderno conecta por ID e senha | Tela do XP aparece; teclado e mouse funcionam |
| X5 | Transferência de arquivo | Envia e recebe |
| X6 | Instalação opcional | Serviço instalado; acesso após reiniciar a VM |

Qualquer mensagem de erro: foto da tela com o texto completo (nome da DLL ou da função). Os arquivos
de registro ficam em `%APPDATA%\UNITECH-Remote\log`.

## Arquivo de diagnóstico (Windows XP, Vista e 7)
Nesses sistemas o lançador grava as etapas da abertura em `UNITECH-Remote-Suporte-diagnostico.txt`,
ao lado do `.exe` e na pasta temporária do usuário. Registra apenas as etapas (Windows detectado,
motor escolhido, pasta de extração, arquivos, se o motor iniciou e, se encerrou em menos de 8 s,
o código de saída). Não registra ID, senha nem conteúdo de tela. Em qualquer falha sem mensagem,
enviar esse arquivo.
