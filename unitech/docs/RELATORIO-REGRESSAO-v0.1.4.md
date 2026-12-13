# Relatório de regressão — UNITECH Remote Suporte v0.1.4-alpha (homologação interna)

Base de comparação: v0.1.3-alpha (mantida publicada para comparação e recuperação).
Build Windows: GitHub Actions 49102832669, testes repetidos em 49112425259. Build Android: 49127553774 (mesmo código do build Windows).

## O que mudou da 0.1.3 para a 0.1.4
| Área | Mudança | Arquivos |
|---|---|---|
| Chat de voz (Windows e Android) | Detecta microfone entregando só zeros por 6 s durante a chamada e avisa o técnico ("Microfone do cliente sem sinal" / "Microfone sem sinal") | `src/unitech_audio_diag.rs`, `src/server/connection.rs`, `src/client/io_loop.rs`, `src/client.rs` |
| Android | Variante Suporte sem serviço de acessibilidade; câmera, início automático e link `rustdesk://` retirados; aceite obrigatório de cada sessão no Android; divulgação da acessibilidade (variante Controle) | `flutter/android/...`, `flutter/lib/...`, `src/unitech.rs` (só Android), `src/lang/pt_BR.rs` |
| Versão | 0.1.4-alpha | `src/unitech.rs`, `flutter/lib/unitech.dart`, workflows |

Nada mudou em: servidor e VPS, serviço Windows, privilégios administrativos, IDs, configurações,
identidade visual, rede P2P/relay, captura e reprodução de áudio.

## Chat de voz — análise da falha relatada na 0.1.3
Ver `DIAGNOSTICO-AUDIO.md`. Resumo:
- No teste físico de 13/12, o PC atendido ("JV") enviou exatamente 801 blocos de áudio em cada
  tentativa e parou. É o "portão de silêncio" do RustDesk original: depois de 800 blocos de zero
  absoluto, ele deixa de enviar. O microfone do JV entregou **silêncio digital** durante toda a
  chamada.
- Nenhuma alteração entre 0.1.1, 0.1.2 e 0.1.3 toca no caminho do áudio.
- No CI, silenciar o microfone pelo Windows (como a tecla de mudo do notebook) produz exatamente
  esse padrão.
- **A causa raiz no computador do JV ainda não está comprovada.** Faltam os registros daquele
  computador e os testes físicos V1–V12. **A 0.1.4 não corrige a falha:** o aviso só torna o
  problema visível. A falha não deve ser considerada resolvida sem áudio audível nos dois sentidos.

## Resultados automáticos (todos aprovados)
| Grupo | Testes | 0.1.3 | 0.1.4 |
|---|---|---|---|
| Servidor de homologação | S1, S2 (9/9) | Aprovado | Aprovado |
| Portátil, MSI, serviço, metadados | T01, T02, T02b, T15 | Aprovado | Aprovado |
| Servidor fixo e política de administrador | C0, C1, C2, T18 | Aprovado | Aprovado |
| ID, registro, conexão por ID e senha, persistência | T03, T03b, T05, T04 | Aprovado | Aprovado |
| Privilégios administrativos / serviço LocalSystem / recuperação | P1–P4 | Aprovado | Aprovado |
| Desinstalação, conexões de rede | T19, R1 | Aprovado | Aprovado |
| Chat de voz (áudio virtual) | A0–A7 | Aprovado | Aprovado |
| Voz contínua depois de 20 s (novo) | A7b | — | Aprovado |
| Aviso de microfone sem sinal (novo) | A8, A8b | — | Aprovado |
| Atualização a partir da v0.1.2 | U0–U8 | Aprovado | Aprovado |
| Atualização a partir da v0.1.3 (novo) | U0–U8 | — | Aprovado (mesmo ID, salt, serviço, pasta; uma única instalação) |
| Android no emulador | A0 (permissões, novo), A1–A7 | A1–A7 aprovados | Aprovado |

Evidências: `UNITECH-Remote-Suporte-Testes-Windows.zip`, `-Testes-Chat-de-Voz.zip`,
`-Testes-Atualizacao.zip` e `-Testes-Android.zip`, na release. Elas trazem os resultados e as
capturas de tela reais.

Limite dos testes automáticos: técnico e cliente rodam na mesma máquina, com servidor local e
cabo de áudio virtual. Portátil↔portátil, usuário comum × administrador, relay, redes diferentes,
chamadas longas e voz audível dependem dos testes físicos.
