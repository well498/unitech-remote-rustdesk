# Resultados da homologação física — UNITECH Remote Suporte

## Registro 1 — 13/12/2026 (testes do responsável técnico da UNITECH)

### Versão efetivamente testada: **v0.1.3-alpha** (Windows)
Identificação feita no computador do técnico (desktop-svb9753), sem depender de memória:

| Evidência | Valor | Conclusão |
|---|---|---|
| Metadados de `C:\Program Files\UNITECH-Remote\UNITECH-Remote.exe` | ProductName "UNITECH Remote Suporte", versão de arquivo 1.5.4+72 | O nome comercial entrou na 0.1.3; descarta a 0.1.2 |
| Números de linha do código nos registros (`io_loop.rs:631`, `io_loop.rs:2315`, `unitech_audio_diag.rs:161`) | Iguais aos da 0.1.2/0.1.3; na 0.1.4 são 638 e 2330 | Descarta a 0.1.4 e a 0.1.5 |
| Data de instalação dos arquivos | 13/12/2026 06:26 (horário de Brasília); a 0.1.4 só foi publicada à tarde | Compatível somente com a 0.1.3 |
| SHA-256 `UNITECH-Remote.exe` instalado | `465f5e55442ec4909adc82fecbbe1b94055213f89b24e26b7694c7dad8b159a2` | Referência para conferências futuras |
| SHA-256 `librustdesk.dll` instalado | `de4bf2b1592a56cea7ccce3a8febdc99c266624f8e2a4a08370e15cb75d298ba` | Referência para conferências futuras |

Instalador correspondente: `UNITECH-Remote-Suporte-Setup-x64.msi` da v0.1.3-alpha, SHA-256
`350b4409cdd5ea3c6035ec825fd33dca8a6e6b693b9219ae1d6c0eba7dea3c50`.
Lado atendido: PC "JV" (desktop-3qf85g7), informado como a mesma versão (conferir o executável
desse PC no próximo registro).

Condições: Windows nos dois lados; rede local; conexão direta (P2P, `is_local: true`) pelo
servidor `remote.unitechmedical.com.br`; microfones internos (Intel Smart Sound).

### Funcionalidades aprovadas
| Funcionalidade | Resultado |
|---|---|
| Acesso remoto | Aprovado |
| Controle de teclado e mouse | Aprovado |
| Vídeo (imagem da tela) | Aprovado |
| Chat de voz (audível nos dois sentidos) | Aprovado em 13/12 12:58–13:13 (chamadas de 5, 3 e 1 min, contínuas) |
| Chat de texto | Aprovado |
| Transferência de arquivos | Aprovado |
| Copiar e colar | Aprovado |

### Ocorrência em investigação (não bloqueia este registro)
Falha **intermitente** do chat de voz em 13/12 entre 08:05 e 08:07, logo após o PC do cliente voltar
a ficar online: o microfone do cliente entregou silêncio digital e a voz não chegou ao técnico.
Na mesma versão, sem reinstalação, a voz funcionou à tarde. Análise em `DIAGNOSTICO-AUDIO.md`.
O motor de áudio não foi alterado; o aviso de microfone sem sinal e o diagnóstico de captura
seguem nas versões de teste para identificar a causa se ela voltar a ocorrer.

### Ainda não homologado fisicamente
- Privilégios administrativos, UAC, tela de bloqueio, acesso antes do login e reconexão após
  reinicialização (`TESTE-PRIVILEGIOS-ADMINISTRATIVOS.md`).
- Android em aparelho físico (F1–F9 de `HOMOLOGACAO-FISICA-v0.1.4.md`).
- Conexão por relay e entre redes diferentes; chamadas acima de 10 minutos.

## 13/12/2026 — Android • relato de Wellington

Após receber o link do APK universal da execução 49158889560, Wellington informou que testou o app e funcionou. Resultado geral positivo. Aparelho, versão instalada e cenários individuais não foram discriminados. Não atribuir aprovação integral a F1–F9 nem ao Windows.


## 13/12/2026 — confirmação funcional do proprietário (22h18, Brasília)

Wellington confirmou expressamente que todas as oito funcionalidades enumeradas pelo ChatGPT funcionaram: conexão Windows entre computadores; conexão entre redes diferentes; acesso pelo Android; voz e microfone nos dois sentidos; reprodução do áudio remoto; transferência de arquivos; reconexão após reiniciar; atualização sem perder o ID. Resultado: aprovado por relato do proprietário para esses cenários. Versões instaladas, hashes, aparelhos, duração das chamadas e transporte P2P/relay não foram informados; não inferir aprovação de UAC, pré-login, Play Protect ou de todos os casos F1–F9. Causa raiz da antiga intermitência de áudio não comprovada. Não repetir os oito testes por rotina; confirmar apenas evidências específicas restantes antes de liberação comercial. Nenhuma alteração funcional, release ou mudança de infraestrutura autorizada nesta etapa.
