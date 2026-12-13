# Chat de voz — diagnóstico e causa raiz (12/12/2026)

## Sintoma relatado
Na chamada de voz, o microfone do técnico "não capta" e o cliente não ouve nada.

## Método
1. Instrumentação sem gravar conteúdo (`src/unitech_audio_diag.rs`): a cada 5 s cada processo
   registra `[audio-diag] cap= lvl= peak= enc= tx_voice= rx= dec= drop_not_ready= out_cb= out_pcm= out_silence= err=`.
2. Reprodução automatizada em Windows (GitHub Actions, `windows-2022`) com cabo de áudio virtual
   VB-CABLE: um tom de 1 kHz toca no dispositivo de saída e entra como "microfone"
   (`CABLE Output`). Técnico e cliente rodam na mesma máquina, cliente como serviço (SYSTEM).
3. Comparação com o RustDesk original: o caminho de áudio da UNITECH é idêntico ao do RustDesk
   1.5.4 (só ganchos de contagem foram adicionados); o 1.5.5 não tem nenhuma mudança de áudio
   em relação ao 1.5.4.

## Evidência
| Execução | Privacidade do microfone (técnico) | Técnico | Cliente |
|---|---|---|---|
| 49027318575 | não permitida (padrão do runner: chave do usuário vazia) | `Error of audio service: ... Access is denied. (0x80070005)` a cada 1 s; `cap=0 tx_voice=0` | capta o microfone (`Input device: CABLE Output`, ~-11 dBFS, `enc`≈500/5 s); técnico recebe e reproduz (`rx`≈500, `out_pcm`≈480 000/5 s) |
| 49028319005 | **Allow** | `cap`≈441 882 amostras/5 s, `tx_voice`≈500/5 s | `rx`≈500, `dec` e `out_pcm` cheios → voz do técnico chega e é reproduzida |

## Causa raiz
Quando o Windows não permite que **aplicativos da área de trabalho acessem o microfone**
(Configurações → Privacidade e segurança → Microfone), a abertura do microfone falha com
`E_ACCESSDENIED (0x80070005)`. O RustDesk original apenas grava o erro no log e tenta de novo a
cada segundo: a chamada continua "ativa" e o outro lado não recebe nada, sem nenhum aviso.
O processo do cliente instalado roda como serviço (SYSTEM) e não é afetado por essa
configuração; o técnico (aplicativo do usuário) e o cliente **portátil** são.

## Correção (0.1.1-alpha)
- O técnico vê o aviso **"Microfone bloqueado"** com o caminho exato da configuração.
- Se o microfone negado for o do cliente, o técnico recebe "Microfone do cliente bloqueado".
- Nenhuma alteração no motor de áudio, codec, transporte ou criptografia.

## O que ainda precisa de confirmação física
Contadores provam envio, recepção e entrega ao dispositivo de saída; **não** provam que uma
pessoa ouviu. O chat de voz só será considerado concluído após o teste com dois computadores
físicos, com voz audível nos dois sentidos (`TESTE-DOIS-COMPUTADORES.md`).

---

# Chat de voz na 0.1.3-alpha — análise da regressão relatada em 13/12/2026

## Sintoma
No teste físico da 0.1.3-alpha, o técnico (desktop-svb9753) não ouviu o cliente (PC "JV",
ID 126784305, desktop-3qf85g7). Na véspera (12/12, 20:37), entre os mesmos dois computadores, a voz
funcionou nos dois sentidos durante 2 minutos.

## Evidência (registros do computador do técnico)
Contadores `[audio-diag]` a cada 5 s (`tx_voice` = voz enviada pelo técnico, `rx` = pacotes de
áudio recebidos do cliente):

| Sessão | Conexão | Técnico → cliente | Cliente → técnico |
|---|---|---|---|
| 12/12 20:37 (funcionou) | relay pelo IP do servidor | ~500/5 s contínuo | ~500/5 s contínuo por 2 min |
| 13/12 08:05 | direta na rede local (`is_local: true`) | ~500/5 s contínuo | 502 + 299 = **801** pacotes, depois 0 |
| 13/12 08:06 (áudio desligado/ligado) | idem | contínuo | 318 + 483 = **801**, depois 0 |
| 13/12 08:07 (nova sessão) | idem | contínuo | 499 + 302 = **801**, depois 0 |

## Análise por etapa
- Estabelecimento e aceite da chamada: OK (o serviço de áudio do cliente reinicia para o
  microfone e a chamada segue aberta até ser encerrada pelo técnico).
- Captura, codificação e envio no técnico: OK (nível de voz −35 a −60 dBFS, ~500 pacotes/5 s).
- Recepção, decodificação e reprodução no técnico: OK enquanto chegam pacotes (`dec`/`out_pcm`
  acompanham `rx`; sem erros).
- **Captura no cliente: entregou somente zeros absolutos.** O RustDesk original tem um "portão de
  silêncio" (`MAX_AUDIO_ZERO_COUNT = 800` em `src/server/audio_service.rs`): depois de 800 blocos
  seguidos de zeros exatos, para de codificar até chegar uma amostra diferente de zero. O cliente
  mandou exatamente 801 blocos em cada tentativa: o contador nunca foi zerado, ou seja, **nenhuma
  amostra com sinal** saiu do microfone do cliente. No Windows os blocos só existem se o
  dispositivo de captura estiver entregando dados, então o microfone estava aberto e "mudo".
- Rede (P2P/relay): não explica. Áudio do sistema do cliente (antes da chamada) chegou contínuo
  pela mesma conexão direta, e a voz do técnico seguiu pela mesma conexão.

## Comparação de código 0.1.1 → 0.1.2 → 0.1.3
De 0.1.2 para 0.1.3, as mudanças no programa Windows foram o nome exibido (título, bandeja,
traduções, metadados do executável e do MSI) e a política de recuperação do serviço
(`sc failure`). Nenhuma toca captura, seleção de dispositivo, codificação, transporte ou
reprodução de áudio. De 0.1.1 para 0.1.2 houve servidor por nome e bloqueio de configurações, sem
alteração no áudio.

## Situação da causa
Comprovado: o microfone do computador do cliente entregou silêncio digital durante a chamada, e o
programa ficou mudo **sem avisar ninguém**.
Pendente de comprovação: por que o microfone daquele computador entregou zeros (privacidade do
Windows para o processo que captura, tecla de mudo, dispositivo de entrada padrão,
instalado × portátil). Isso depende dos registros do próprio computador do cliente.

## Correção na 0.1.4-alpha
- Detecção de silêncio digital no microfone durante a chamada, nos dois lados: se o microfone
  entregar somente zeros por 6 s, o técnico recebe "Microfone do cliente sem sinal" (ou
  "Microfone sem sinal", se for o dele), com o que conferir. A ocorrência também fica registrada no log.
- Testes automáticos novos: A7b (voz contínua nos dois sentidos depois de 20 s, que pegaria um corte
  como o observado), A8/A8b (aviso de microfone sem sinal) e atualização a partir da 0.1.3.

## Investigação por item (13/12/2026, após a publicação da 0.1.4 para homologação interna)

| Item | O que o código faz | Situação |
|---|---|---|
| Portátil × instalado | Portátil: captura no processo do usuário. Instalado: captura no processo `--server` do serviço, que roda como **SYSTEM** na sessão do usuário (P3) | CI: instalado capta e transmite (A6–A7b). Físico: V1–V4 |
| Administrador × usuário comum | O portátil "como administrador" capta no processo elevado do usuário; o comum, no processo normal. A privacidade do microfone vale para a conta que captura | Físico: V6–V7 |
| Serviço LocalSystem | Para o serviço, valem as chaves de privacidade da conta SYSTEM, não as do usuário logado | O registro `[audio-env]` mostra `conta=` e `privacidade=` |
| Sessão interativa | O `--server` fica na sessão do usuário (P3). Sem usuário logado, o Windows 11 pode não liberar áudio | Físico: V8 |
| Seleção automática | Ao aceitar a chamada, o lado atendido escolhe o **microfone padrão do Windows (função "Console")**. O padrão de "Comunicações" (usado por Teams e Zoom) é ignorado | Possível causa de microfone errado/mudo. O registro mostra `entrada_padrao` e `entrada_da_chamada` |
| Seleção manual | O técnico escolhe o microfone dele na barra da sessão. Se o nome ficar vazio, o Windows capta o **som do sistema** (loopback), não o microfone | Comportamento original do RustDesk, mantido |
| Troca do padrão durante a chamada | O dispositivo é escolhido no aceite e não muda durante a chamada | Físico: V9 |
| Chamadas longas | Envio contínuo confirmado depois de 20 s (A7b) | Físico: V11 (10 min) |
| Mudo do Windows / tecla de mudo | Produz exatamente o padrão observado no PC do JV (zeros e corte após 801 blocos), comprovado no CI (A8) | Principal hipótese, a confirmar com `mudo_no_windows=` |

Novo na 0.1.5 (em validação): linha `[audio-env]` no início de cada chamada e quando o microfone
fica sem sinal, com conta (SYSTEM/usuário), microfone padrão, microfone da chamada, microfone
configurado, **mudo no Windows e volume** do microfone padrão, e as três chaves de privacidade.
Somente leitura: nada é alterado.

## Teste de microfone e indicador de nível (proposta)
O RustDesk original não tem medidor de nível nem teste de microfone. A tela de configurações só
traz a lista "Dispositivo de entrada de áudio", que serve ao áudio transmitido e não à chamada.
Proposta, usando a mesma biblioteca de captura (cpal) e o cálculo de nível que já existe em
`unitech_audio_diag`:
1. Em Configurações > Áudio, um botão "Testar microfone" que capta por 5 s o microfone escolhido
   (ou o padrão) e mostra uma barra de nível, além do aviso "silêncio absoluto: microfone mudo
   ou bloqueado" quando só chegarem zeros.
2. Durante a chamada, um indicador de nível ao lado do botão de voz, alimentado pelos contadores
   que já existem (o nível captado localmente e a chegada de áudio do outro lado).
Limitação: no programa instalado, o teste da tela de configurações capta como usuário, e a
chamada capta como SYSTEM. Por isso o item 2 e o registro `[audio-env]` continuam necessários.

## Reclassificação: falha intermitente (13/12/2026, 14:27)
Novo teste físico, **sem reinstalar nem atualizar** (mesma 0.1.3, mesmos computadores, mesmos
microfones): a voz funcionou nos dois sentidos.

Comparação dos registros do técnico (desktop-svb9753 ↔ JV, desktop-3qf85g7):

| | Chamadas com falha (08:05–08:07) | Chamadas que funcionaram (12:58–13:13) |
|---|---|---|
| Conexão | Direta na rede local (`is_local: true`, TCP punch) | **A mesma**: direta na rede local |
| Microfone do técnico | Grupo de microfones (Intel Smart Sound), −35 a −60 dBFS, ~500 blocos/5 s | Igual |
| Abertura da captura | `Input device` → `Default output format` → envio no 1º intervalo | Igual, mesma ordem e tempos |
| Áudio do sistema do JV antes da chamada | Contínuo (~550/5 s) | Contínuo (~550/5 s) |
| Voz do JV | 801 blocos de zero absoluto e corte (3 vezes) | Contínua por 5 min, 3 min e 1 min (~500/5 s) |
| Reabertura da captura do JV (áudio desligado/ligado às 08:06, nova sessão às 08:07) | **Não recuperou**: de novo 801 blocos de zeros | — |
| Situação do PC do JV | Aparecia **offline** às 07:42 e voltou pouco antes das 08:04 | Ligado havia horas |

Conclusões:
- **A conexão (P2P × relay) está descartada como causa:** as chamadas que funcionaram também foram
  diretas na rede local.
- A inicialização da chamada e a abertura dos dispositivos foram iguais nos dois casos, do lado
  do técnico.
- No PC do JV, o microfone entregou zeros por **pelo menos 2,5 minutos, logo depois que o
  computador voltou a ficar online**, e reabrir a captura não resolveu. Horas depois, tudo
  funcionou sem nenhuma mudança no programa.
- Hipótese mais provável, **ainda não comprovada**: um estado temporário do microfone ou do
  Windows no PC do JV depois de ligar ou acordar. Exemplos: driver Intel Smart Sound ainda
  iniciando, microfone mudo, privacidade. Só os registros do próprio PC do JV, com a linha
  `[audio-env]` da 0.1.5, confirmam ou descartam isso.
- **Recuperação automática:** a reabertura já foi testada na prática (desligar/ligar áudio e nova
  sessão) e não recuperou. Reiniciar a captura automaticamente não teria resolvido esse episódio,
  então o motor de áudio original fica mantido. O aviso de "sem sinal" e o diagnóstico continuam.

Próximo teste que distingue as hipóteses: com a 0.1.5 nos dois PCs, ligar o PC do cliente a frio
(e também acordá-lo da suspensão) e iniciar uma chamada nos primeiros 5 minutos. Repetir após
30 minutos. Guardar os registros dos dois lados.
