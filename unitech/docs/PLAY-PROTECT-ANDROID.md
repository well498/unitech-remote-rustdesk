# Bloqueio do Google Play Protect no Android — causa, correção e caminho para distribuição

Ocorrência (13/12/2026): ao instalar o `UNITECH-Remote-Suporte-Android-*-TESTE.apk` da v0.1.3-alpha
em um Xiaomi Poco X6, o Play Protect exibiu "O app foi bloqueado para proteger seu dispositivo. Esse
app pode pedir acesso a dados sensíveis. Isso pode aumentar o risco de roubo de identidade ou
fraude financeira."

## 1. Causa técnica

**Proteção reforçada contra fraudes do Google Play Protect.** No Brasil (piloto desde 26/06/2024,
hoje ampliado), o Play Protect bloqueia automaticamente a instalação quando as duas condições
abaixo acontecem juntas:

1. o APK vem de uma **fonte de download pela internet**: navegador, aplicativo de mensagens
   (WhatsApp, Telegram…) ou gerenciador de arquivos; e
2. o APK **declara** uma destas permissões: `RECEIVE_SMS`, `READ_SMS`,
   `BIND_NOTIFICATION_LISTENER_SERVICE` ou **`BIND_ACCESSIBILITY_SERVICE`**.

Evidências:
- A mensagem exibida no Poco X6 é a mensagem documentada pelo Google para esse bloqueio
  ("This app can request access to sensitive data. This can increase the risk of identity theft
  or financial fraud"), na página de orientação a desenvolvedores do Play Protect
  (https://developers.google.com/android/play-protect/warning-dev-guidance, seção "App blocked to
  protect your device").
- O APK publicado declara o serviço `com.carriez.flutter_hbb.InputService` protegido por
  `android.permission.BIND_ACCESSIBILITY_SERVICE` (conferido no manifesto final do APK publicado,
  SHA-256 `0d6bafddd942…49336aeb0ead`). Ele não declara SMS nem ouvinte de notificações: a
  acessibilidade é a **única** permissão da lista presente.
- O manifesto é idêntico ao do RustDesk oficial, que também é bloqueado nessas condições. O próprio
  RustDesk saiu da Google Play em 2023 por causa de golpes com acesso remoto.
- O bloqueio é por **declaração no manifesto**: acontece antes de o aplicativo abrir. Não depende do
  código, da assinatura nem do servidor.

**Prova definitiva no aparelho** (testes F1–F3 da seção 6): o APK da v0.1.4 sem o serviço de
acessibilidade, instalado pela mesma via (gerenciador de arquivos), não deve mais exibir essa
mensagem. Se exibir, a causa não está comprovada e o caso vai para a revisão do Google (seção 5).

### Segundo bloqueio previsto: verificação de desenvolvedor (em vigor no Brasil desde 30/09/2026)
Em aparelhos Android certificados no Brasil, todo aplicativo instalado fora de uma loja precisa
estar **registrado por um desenvolvedor com identidade verificada** no Google. Os APKs da UNITECH
ainda não estão registrados (e os `-TESTE` usam chave de depuração descartável). Depois que o
bloqueio de fraude for resolvido, o Poco X6 pode passar a recusar a instalação por esse motivo.
Isso é um requisito do Android, não uma falha do aplicativo: a correção é o registro (seção 4).

Outros pontos encontrados na auditoria (não causam a mensagem, mas impedem distribuição comercial):
- APKs `-TESTE` assinados com chave de depuração ("CN=Android Debug"), **diferente em cada APK**
  (o arm64 e o universal têm certificados distintos): um não atualiza o outro, e nenhum atualiza
  para a versão oficial (é preciso desinstalar antes).
- Assinatura somente v1+v2 (o `apksigner` da assinatura oficial acrescenta a v3).

## 2. Medidas corretivas implementadas (branch `fix/android-play-protect`, v0.1.4-alpha)

| Medida | Efeito |
|---|---|
| Duas variantes de compilação. **`suporte`** (download direto): sem serviço de acessibilidade. **`controle`**: com o serviço de acessibilidade, para Google Play ou instalação por ADB | O APK de download direto não declara nenhuma permissão da lista do Play Protect |
| Na variante `suporte`, a linha "Controle de Entrada" vira o aviso "Esta edição não permite que o técnico controle este aparelho: ele só vê a tela que você compartilhar" | Transparência: a função não fica escondida, ela não existe nessa variante |
| Removidos `CAMERA` (leitor de QR), `RECEIVE_BOOT_COMPLETED` + receptor exportado, link `rustdesk://` e a tela de QR | Menos permissões e menos pontos de entrada externos (detalhes em `PERMISSOES-ANDROID.md`) |
| Android exige **aceitar cada sessão tocando em "Aceitar"** (`approve-mode=click` fixo, somente no Android) | Consentimento explícito antes de qualquer pessoa ver a tela; senha sozinha não abre sessão |
| Texto da acessibilidade (variante `controle`) reescrito como **divulgação em destaque**: o que é acessado, para quê, que nada é gravado e como desativar | Requisito da política de acessibilidade do Google Play |
| Verificação automática de permissões em todo build (lista aprovada) | Uma biblioteca nova não consegue acrescentar permissão sem passar por avaliação |

Consentimento explícito por recurso (o Android e o aplicativo pedem; nada é concedido sozinho):
- **Captura de tela:** janela do sistema (MediaProjection) a cada início do serviço, depois do aviso
  contra golpes já existente no aplicativo ("Você pode estar sendo ENGANADO!").
- **Sessão / controle remoto:** cada conexão precisa ser aceita no aparelho; o usuário vê quem está
  conectado e pode encerrar a qualquer momento; notificação permanente durante a sessão.
- **Microfone:** permissão do Android na primeira vez e aceite da chamada de voz a cada uso.
- **Acessibilidade (somente `controle`):** divulgação em destaque no aplicativo e ativação manual
  pelo usuário em Configurações > Acessibilidade; pode ser desativada a qualquer momento.

O que **não** foi feito, por ser contorno ou ocultação: desativar ou orientar a desativar o Play
Protect; baixar o recurso de controle depois de instalado; renomear ou disfarçar permissões;
distribuir a variante `controle` por download direto.

Não foram alterados: identidade visual, servidor, versão Windows e VPS.

## 3. Funcionalidades por variante

| Função | `suporte` (download direto) | `controle` (Google Play / ADB) |
|---|---|---|
| Controlar computadores Windows a partir do celular | Sim | Sim |
| Técnico ver a tela do Android (sessão aceita no aparelho) | Sim | Sim |
| Técnico tocar/digitar no Android | **Não** | Sim |
| Transferência de arquivos, chat, chat de voz | Sim | Sim |
| P2P e relay, Wi-Fi/4G/5G | Sim | Sim |

Limitação real da variante `suporte`: no atendimento a um celular, o técnico orienta o usuário
vendo a tela, mas não toca por ele. Para controle completo do Android o caminho legítimo é a
variante `controle` pela Google Play (seção 4).

## 4. Distribuição oficial — requisitos e custos (nada foi contratado)

| Caminho | Resolve | Custo | Requisitos |
|---|---|---|---|
| **A. Conta de organização na Google Play Console** (recomendado) | Publicar na Google Play (instalação pela loja não sofre o bloqueio de download direto); **também registra** o APK distribuído fora da loja na verificação de desenvolvedor | US$ 25, pagamento único | Número D-U-N-S da UNITECH BRASIL (gratuito na Dun & Bradstreet, até ~30 dias), site da empresa verificado no Google Search Console, verificação de identidade. Contas de organização **não** precisam do teste fechado de 12 testadores por 14 dias (exigido só de contas pessoais novas) |
| B. Android Developer Console (somente fora da loja) | Registro do APK de download direto | US$ 25, pagamento único | D-U-N-S, site verificado, verificação de identidade |
| C. Instalação por ADB (cabo/computador) | Instalação de teste e aparelhos da própria UNITECH | Sem custo | Não serve para clientes; o Google mantém o ADB fora da verificação de desenvolvedor |

Para publicar a variante `controle` na Google Play ainda é preciso:
- política de privacidade publicada (o que é acessado, nada gravado, servidor próprio);
- **declaração de uso da API de Acessibilidade** no Play Console, com vídeo curto mostrando a
  divulgação em destaque e o consentimento; o Google revisa e pode recusar (acesso remoto não é
  "ferramenta de acessibilidade", então não usamos `isAccessibilityTool`);
- formulário de segurança de dados, classificação de conteúdo e declaração do serviço em primeiro
  plano (`mediaProjection`, `microphone`, `specialUse`).

Risco a considerar: por causa de golpes, o Google analisa com rigor apps de acesso remoto com
acessibilidade. A aprovação não é garantida. A variante `suporte` continua sendo a base segura.

**Chave de assinatura e registro:** o registro vincula o identificador
`br.com.unitechbrasil.remotesuporte` ao certificado da chave da UNITECH. Por isso a chave definitiva
(`ASSINATURA-ANDROID.md`) precisa ser gerada **antes** do registro e usada em todos os APKs.

## 5. Revisão oficial do Google Play Protect (se o bloqueio continuar indevidamente)

O Google orienta a recorrer **somente depois** de ajustar o aplicativo às regras. Para a variante
`suporte` (sem nenhuma permissão da lista), um bloqueio persistente seria indevido. Para a variante
`controle` por download direto, o recurso tende a ser negado: as orientações do Google só aceitam
acessibilidade para tecnologia assistiva.

Formulário: https://support.google.com/googleplay/android-developer/contact/protectappeals

Dados a enviar (preparados):
- Aplicativo: UNITECH Remote Suporte, `br.com.unitechbrasil.remotesuporte`, versão 0.1.4-alpha
  (código 104), desenvolvedor UNITECH BRASIL (D-U-N-S quando houver).
- Certificado de assinatura: SHA-256 da chave oficial (`keytool -list -v`).
- APK exato que foi bloqueado e seu SHA-256, mais o link de download oficial (página de releases
  do GitHub).
- Descrição: suporte técnico remoto de uma empresa de equipamentos médicos para os próprios
  clientes, com servidor próprio (`remote.unitechmedical.com.br`). Cada sessão precisa ser aceita no
  aparelho, com notificação permanente e opção de encerrar. Código-fonte público (AGPL-3.0):
  https://github.com/well498/unitech-remote-rustdesk
- Permissões: a lista de `PERMISSOES-ANDROID.md`, com a observação de que a variante de download
  direto não declara SMS, notificações nem acessibilidade.
- Aparelho e mensagem: modelo, versão do Android, origem da instalação e captura da tela do bloqueio.

## 6. Testes em aparelhos físicos (a executar)

Play Protect **ativo** em todos os testes. Registrar modelo, versão do Android e capturas de tela.

| Teste | Como | Resultado esperado |
|---|---|---|
| F1 | Poco X6: v0.1.3 `-TESTE` pelo gerenciador de arquivos | Bloqueio de fraude (situação atual, já observada) |
| F2 | Poco X6: v0.1.4 `suporte` pelo gerenciador de arquivos | **Sem** a mensagem de fraude. Se aparecer o aviso de **desenvolvedor não verificado**, a causa está isolada e falta só o registro (seção 4) |
| F3 | Poco X6: v0.1.4 `suporte` por ADB (`adb install`) | Instala (confirma que o APK não é tratado como malicioso) |
| F4 | Depois do registro: v0.1.4 `suporte` assinado com a chave oficial, pelo navegador | Instala sem bloqueio (critério de aprovação) |
| F5 | Celular controla Windows (Wi-Fi e 4G/5G): tela, mouse, teclado, arquivos, chat, voz | Funciona |
| F6 | Windows vê a tela do Android: pedido aparece, sessão só começa depois de "Aceitar", usuário encerra | Funciona; sem aceite não há sessão |
| F7 | Voz audível nos dois sentidos Android ↔ Windows | Funciona |
| F8 | Variante `controle` por ADB: divulgação aparece antes das configurações; técnico toca/digita depois da ativação manual | Funciona |
| F9 | Um segundo aparelho de outra marca (ex.: Samsung) repetindo F2/F4 | Mesmo resultado |

Testes automáticos já executados no emulador (sem Play Protect, que não existe no emulador):
instalação, abertura, idioma, nome, servidor e chave corretos, opções de rede ocultas e conferência
das permissões (A0–A7).
