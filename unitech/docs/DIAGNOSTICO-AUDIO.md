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
