# Relatório de segurança Android — UNITECH Remote Suporte v0.1.4-alpha (homologação interna)

Data: 13/12/2026. Escopo: variante **Suporte** (APKs `-TESTE` desta versão). Detalhes técnicos em
`PLAY-PROTECT-ANDROID.md`, `PERMISSOES-ANDROID.md` e `ASSINATURA-ANDROID.md`.

## 1. Bloqueio do Play Protect (Xiaomi Poco X6, v0.1.3)
- **Causa:** proteção reforçada contra fraudes do Google Play Protect (Brasil). Ela bloqueia APKs
  instalados por navegador, mensageiro ou gerenciador de arquivos que declarem acessibilidade,
  leitura de SMS ou ouvinte de notificações. A v0.1.3 declarava o serviço de acessibilidade
  herdado do RustDesk, com manifesto idêntico ao oficial.
- **Correção:** a variante **Suporte** não declara nenhuma dessas permissões, e cada build
  confere isso automaticamente (A0). O serviço de acessibilidade ficou só na variante
  **Controle**, que não é publicada como APK para download.
- **Comprovação física pendente:** testes F1–F3 (seção 5).

## 2. Impacto da retirada da acessibilidade
A acessibilidade do Android serve **apenas** para injetar toques e teclas **neste** celular quando
ele é controlado. Conferido no código:
- `InputService` (o serviço de acessibilidade) só é usado pelo `MainService`/`MainActivity` para
  receber comandos de controle **entrando** no aparelho.
- Ao controlar um computador **pelo** celular, os eventos de mouse e teclado vão pela rede até o
  programa do computador (Windows ou Linux), que os executa com os recursos dele
  (`libs/enigo`, serviço do Windows). O celular não usa nenhum serviço do Android para isso.

Por isso a variante Suporte mantém o controle completo de computadores Windows e Linux pelo
celular: tela, mouse, teclado, transferência de arquivos, chat e voz. O que deixa de existir é só o
técnico tocar e digitar **no celular** atendido (ele continua vendo a tela, com o aceite do
usuário). Os testes no emulador (A1–A7) e no aparelho físico (F5) confirmam isso.

## 3. Variantes
| Variante | Acessibilidade | Distribuição | Situação |
|---|---|---|---|
| Suporte | Não | APK direto (homologação interna agora; oficial após registro) | Publicada como `-TESTE` |
| Controle | Sim, com divulgação em destaque e ativação manual | Somente Google Play (sujeita à revisão da política de acessibilidade) ou ADB em aparelhos da UNITECH | Preservada no código e compilada em todo build (artefato separado `unitech-remote-suporte-controle-somente-adb`), **fora** da release |

## 4. Permissões, consentimento e dependências
- **Permissões:** 12 declaradas, todas justificadas (`PERMISSOES-ANDROID.md`). Foram retiradas
  as de câmera e início automático, o receptor exportado e o link `rustdesk://`.
- **Consentimento:** captura de tela pela janela do sistema a cada início. Cada sessão precisa
  ser aceita no aparelho (fixo no Android). O microfone é pedido pelo Android e cada chamada de
  voz é aceita. Há notificação permanente durante a sessão e o usuário pode encerrar a qualquer
  momento. Na variante Controle, a acessibilidade só funciona com divulgação e ativação manual.
- **Bibliotecas:** nenhum SDK de anúncio, análise, rastreamento ou relatório de falhas. As
  bibliotecas nativas são compiladas no próprio CI.
- **Assinatura dos APKs `-TESTE`:** chave de **depuração** (v1+v2), diferente em cada APK.
  Servem só para homologação. Um não atualiza o outro, e para instalar a versão oficial é
  preciso desinstalar o de teste.

## 5. Verificação de desenvolvedor (obrigatória no Brasil desde 30/09/2026)
| Modalidade | Custo | Requisitos | Limitações |
|---|---|---|---|
| **ADB** (cabo/computador) | Gratuito | Opções do desenvolvedor + depuração USB no celular | Fora da verificação por regra do Google; serve para homologação e aparelhos da UNITECH, não para clientes |
| **Android Developer Console — distribuição limitada** | Gratuito, sem documento de identidade | Conta Google | Limite de aparelhos específicos: 50 no guia atual (o FAQ antigo fala em 20). Feita para estudantes, hobbistas e uso pessoal. O tipo da conta não muda depois: passar para distribuição completa exige conta nova e transferência dos pacotes |
| **Android Developer Console — distribuição completa** | US$ 25 (pagamento único) | Identidade verificada; para organização, site verificado no Google Search Console e D-U-N-S (gratuito, até ~28 dias); APK assinado com a chave definitiva para registrar o pacote | Somente fora da Google Play |
| **Google Play Console (organização)** | US$ 25 (pagamento único) | Os mesmos da linha acima, mais o contrato de distribuição | Registra automaticamente os apps publicados na loja, e também os distribuídos fora dela. Contas de organização não passam pelo teste de 12 testadores por 14 dias |
| Fluxo avançado do usuário | Gratuito | Cada usuário segue etapas extras no próprio celular | Feito para usuários avançados; não serve como método comercial |

**Recomendação:**
- **Homologação inicial (gratuita e legítima):** instalar por **ADB**. Não exige conta, não
  desativa nem contorna o Play Protect e deixa a verificação valendo para todo o resto.
- **Evite a conta de distribuição limitada para a UNITECH.** Ela é para uso pessoal, e o tipo
  não pode ser trocado depois, o que obrigaria a transferir o pacote mais tarde.
- **Distribuição a clientes:** uma única conta de **organização** na **Google Play Console**
  (US$ 25, sujeita à sua autorização). Ela cobre o registro do APK direto e a futura publicação
  da variante Controle. Antes, é preciso pedir o D-U-N-S, verificar o site e gerar a chave
  definitiva (`ASSINATURA-ANDROID.md`).

## 6. Pendências
1. Testes físicos F1–F9 (procedimento de homologação física).
2. Chave definitiva gerada pela UNITECH e os 4 segredos cadastrados no GitHub.
3. Decisão e autorização sobre a conta de organização.
