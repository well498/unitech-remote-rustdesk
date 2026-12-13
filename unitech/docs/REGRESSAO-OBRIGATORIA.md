# Suíte de regressão obrigatória — UNITECH Remote Suporte

Toda versão, de teste ou estável, só é publicada com **todos** os testes abaixo aprovados no
mesmo build que será distribuído. A publicação reaproveita os executáveis do build testado e roda
os testes de novo. Cada script confere esta lista: se um teste obrigatório não rodar ou for
removido, a execução é reprovada. Remover um item daqui exige decisão registrada do responsável
técnico.

## Windows — `unitech/ci/e2e-windows.ps1`
| ID | Cobre |
|---|---|
| S1, S2 | Servidor de homologação, protocolo, chave incorreta, relay |
| T01 | Versão portátil inicia |
| T02, T02b | Instalação pelo MSI; metadados (nome UNITECH Remote Suporte) |
| T15 | Serviço instalado, em execução, início automático |
| C0, C1, C2 | Servidor e chave fixos; política de administrador; usuário não altera o servidor |
| T03, T03b, T04 | ID gerado, registrado e preservado após reinício do serviço |
| T05 | Conexão por ID e senha |
| T18 | Chave de servidor incorreta recusada |
| P1–P4 | Serviço LocalSystem automático, recuperação após falha, captura como SYSTEM na sessão do usuário, recuperação mantendo o ID |
| T19 | Desinstalação limpa |
| R1 | Nenhuma conexão fora do servidor UNITECH |

## Chat de voz — `unitech/ci/e2e-audio-windows.ps1`
| ID | Cobre |
|---|---|
| A0, A1 | Áudio do Windows e cliente instalado |
| A2, A4 | Chamada com microfone bloqueado pelo Windows e aviso "Microfone bloqueado" |
| A5 | Encerrar, reconectar e iniciar nova chamada |
| A6, A7 | Voz técnico → cliente e cliente → técnico (enviado, recebido, reproduzido) |
| **A7b** | Voz contínua nos dois sentidos depois de 20 s (permanente) |
| **A8, A8b** | Aviso de microfone com silêncio absoluto, nos dois lados (permanente) |
| **A9** | Diagnóstico identifica o dispositivo real da captura (permanente) |

## Atualização — `unitech/ci/e2e-upgrade-windows.ps1` (a partir da v0.1.2 e da v0.1.3)
U0–U8: uma única instalação, mesmo serviço, mesma pasta, mesmo ID, mesma configuração, atalhos
com o nome novo.

## Android — `unitech/ci/e2e-android.sh` e verificação de permissões
| ID | Cobre |
|---|---|
| A0 (build) | Permissões dentro da lista aprovada; variante Suporte sem acessibilidade |
| A1, A1b | Instalação e identificador próprio |
| A2, A3, A3b | Abre, português do Brasil, nome UNITECH Remote Suporte |
| A4 | Chega ao servidor UNITECH com a chave correta |
| A5, A5b | Servidor e opções de rede ocultos |
| A6, A7 | Sem travamentos nem falhas fatais |

## Testes físicos para a primeira versão estável
Os testes automáticos rodam numa única máquina, com áudio virtual. A versão estável também exige
o registro físico (`HOMOLOGACAO-FISICA-RESULTADOS.md`) de:
- acesso remoto, teclado e mouse, vídeo, voz audível nos dois sentidos, chat de texto,
  transferência de arquivos, copiar e colar (aprovados na v0.1.3 em 13/12/2026);
- privilégios administrativos, UAC, tela de bloqueio, acesso antes do login e reconexão após
  reinicialização (`TESTE-PRIVILEGIOS-ADMINISTRATIVOS.md`);
- Android em aparelho físico (F1–F9);
- relay e redes diferentes, e chamada de voz acima de 10 minutos.
