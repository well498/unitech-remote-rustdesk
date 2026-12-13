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
