# UNITECH Remote Suporte 0.1.3-alpha — homologação de privilégios administrativos

## Como funciona (mecanismos originais do RustDesk, preservados)
- **Instalado (MSI ou "Instalar" no portátil):** serviço Windows `UNITECH-Remote`, conta
  **LocalSystem**, início automático, independente de quem está logado. O serviço inicia o
  processo de captura na sessão ativa com token de SYSTEM, o que permite ver e controlar a **tela
  de login, a tela de bloqueio, a tela segura do UAC** e aplicativos executados como administrador,
  e acompanhar troca de usuário/logoff. Novo na 0.1.3: **recuperação automática** do serviço
  (reinicia após 5 s, 10 s e 60 s).
- **Portátil sem instalar:** roda com os privilégios de quem abriu. O técnico pode usar
  **"Solicitar privilégios administrativos"** (barra da sessão); o cliente aceita o UAC ou o técnico
  informa usuário e senha de um administrador (as credenciais vão ao Windows, nunca ficam
  gravadas). No cliente, o botão **"Conceder privilégios administrativos"** faz o mesmo. Se uma
  janela elevada ficar à frente sem privilégios, o técnico recebe aviso. O botão **Instalar**
  transforma o portátil em instalação permanente.
- Nada desativa UAC, Defender ou qualquer proteção; nenhuma senha administrativa vai no executável.

## Testes automatizados (GitHub Actions, Windows Server 2022)
P1 serviço automático como LocalSystem · P2 recuperação configurada · P3 processo de captura na
sessão do usuário com privilégios de SYSTEM · P4 serviço volta sozinho após ser encerrado à força,
mantendo o ID · U0–U8 atualização da 0.1.2 sem duplicar e mantendo serviço, ID e configuração.
Limite: o runner do GitHub não tem UAC ativo nem permite reiniciar/trocar de usuário — por isso os
itens abaixo exigem computadores reais.

## Testes físicos (Windows 10 **e** Windows 11; cliente com conta administradora **e** conta padrão)
Cliente: MSI instalado, senha permanente definida. Técnico: conectado pelo ID.

| # | Ação no computador remoto (pelo técnico) | Esperado |
|---|---|---|
| 1 | Abrir o Gerenciador de Tarefas | Abre e é controlável |
| 2 | Abrir o Regedit | UAC aparece na sessão; técnico vê e responde |
| 3 | CMD como administrador | Idem; digitação funciona dentro do CMD elevado |
| 4 | PowerShell como administrador | Idem |
| 5 | Responder ao UAC (conta padrão: digitar credenciais de admin) | Tela segura visível e controlável |
| 6 | Instalar um programa | Instalação conclui |
| 7 | Gerenciador de Dispositivos | Abre e é controlável |
| 8 | Configurações de rede | Abre e é controlável |
| 9 | Serviços (services.msc) | Abre e é controlável |
| 10 | Bloquear o computador (Win+L) | Técnico vê a tela de bloqueio e desbloqueia com a senha do Windows |
| 11 | Logoff | Técnico vê a tela de login |
| 12 | Trocar de usuário | Sessão acompanha o novo usuário |
| 13 | Reiniciar o computador | — |
| 14 | Reconectar antes do login | Técnico vê a tela de login e entra |
| 15 | Conferir o ID | Mesmo ID |
| 16 | Teclado e mouse em janelas elevadas | Sem perda de imagem/controle |
| 17 | Chat de voz após elevação e após troca de usuário | Voz audível nos dois sentidos |
| 18 | Atualizar da 0.1.2 para a 0.1.3 | Serviço continua, sem instalação duplicada |
| 19 | Portátil sem instalar: "Solicitar privilégios administrativos" | UAC/credenciais e controle de janelas elevadas |

Registrar: Windows (10/11 e build), tipo de conta, resultado e observação.
