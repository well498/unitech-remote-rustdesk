# Histórico de continuidade — UNITECH Remote Suporte

Registro compartilhado entre ChatGPT, Claude e Wellington. Antes de retomar, ler este arquivo, conferir o HEAD da branch e as execuções do Actions. Acrescentar uma entrada por etapa com autor, data, objetivo, arquivos/commits, evidências, resultado, limitações e próxima ação. Não repetir tarefas concluídas; reexecutar testes somente quando houver alteração relevante ou necessidade de homologar o artefato final.

## 13/12/2026 — transferência de continuidade Claude → ChatGPT

**Responsável:** ChatGPT, a pedido de Wellington. **Branch de trabalho:** `fix/android-play-protect`. Não fazer merge em main, publicar versão estável, alterar VPS ou contratar serviços nesta etapa. Sem cliente Web.

### Ponto de partida (trabalho anterior preservado)
- Release pública para homologação interna: [v0.1.4-alpha](https://github.com/well498/unitech-remote-rustdesk/releases/tag/v0.1.4-alpha), tag 043c6f9e6ef0823aa13794aad1f1f281b90a1643. Windows [49132411567](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49132411567) e Android [49127553774](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49127553774) com sucesso.
- Diagnóstico de áudio 0.1.5: build [49130794660](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49130794660) aprovado para fe156f0; Claude já corrigiu a distinção entre microfone padrão e dispositivo real no commit [d89e453](https://github.com/well498/unitech-remote-rustdesk/commit/d89e453d0ceb0ff9a6ccf222b0b66a1135f7929c). CI [49140636987](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49140636987) estava em execução na consulta. Não repetir a implementação desse diagnóstico.
- Claude consolidou a suíte obrigatória e o registro físico no commit [aacb798](https://github.com/well498/unitech-remote-rustdesk/commit/aacb79835b4dd4ed9beb5a40f0bd24f464ca4026). O técnico testou v0.1.3-alpha, conforme [HOMOLOGACAO-FISICA-RESULTADOS.md](HOMOLOGACAO-FISICA-RESULTADOS.md); acesso remoto, voz, texto, transferência, copiar/colar e vídeo relatados como funcionando. Registro anterior descreve vídeo como imagem da tela; se chamada por câmera for requisito, confirmar separadamente. Áudio voltou a funcionar sem reinstalação; falha intermitente permanece sem causa raiz comprovada. Não extrapolar aprovação à v0.1.5.
- Android: variante Suporte sem acessibilidade, variante Controle separada; assinatura definitiva, verificação de desenvolvedor e teste físico pendentes. Não contornar Play Protect.
- VPS: domínio e hardening documentados; não confundir binário publicado com binário efetivamente implantado. Não mexer na infraestrutura.

### Atividades realizadas pelo ChatGPT
| Commit | Trabalho | Evidência / estado |
|---|---|---|
| [e7a4957](https://github.com/well498/unitech-remote-rustdesk/commit/e7a4957a19906b2bd5fc5578930519afa9ee7b4c) | Atualização de PENDENCIAS.md com estado atual e critérios de liberação, preservando histórico | Commit confirmado |
| [a248344](https://github.com/well498/unitech-remote-rustdesk/commit/a24834409add5631e549b671a19ee9756aad26c9) | Corrigido gate e relatório da suíte Windows e2e-windows.ps1 | Leitura do arquivo gravado conferida |
| [e0a2498](https://github.com/well498/unitech-remote-rustdesk/commit/e0a2498901fd9b64492614289835a2e214728ed2) | Mesma correção em e2e-audio-windows.ps1 | Leitura conferida |
| [68f9165](https://github.com/well498/unitech-remote-rustdesk/commit/68f91654d7acba46193c16b6ccc5181a574b4bcc) | Mesma correção em e2e-upgrade-windows.ps1 | Leitura conferida |

**Motivo da alteração:** o gate anterior somente falhava para REPROVADO, permitindo que um teste obrigatório INCONCLUSIVO (por exemplo T05) fosse aceito. Também registrava testes ausentes após exportar JSON/Markdown, deixando a falha fora dos artefatos. Agora: teste obrigatório ausente entra no relatório antes da exportação; resultado obrigatório diferente de APROVADO impede sucesso. T06/T17 permanecem manuais/inconclusivos permitidos no CI, não dispensados na homologação física. Nenhum teste foi removido, e não houve mudança no executável ou motor de áudio.

**Validação executada:** comparação de leitura após cada gravação; revisão estática de 20 IDs obrigatórios Windows, 11 de áudio e 9 de atualização, todos com definição encontrada; gate antes da exportação e condição estrita presentes. Isso não constitui execução PowerShell ou aprovação do CI. Não alterar/afrouxar T05 apenas para obter sinal verde: se falhar, investigar evidência da sessão.

### Próxima ação objetiva (ainda pendente)
1. Conferir o resultado de 49140636987, que testa d89e453, não as mudanças posteriores. Se falhar, ler logs e corrigir somente a causa comprovada.
2. Executar nova validação Windows e Android para HEAD atual da branch (com run-tests habilitado; sem publicar). O workflow Windows dispara automaticamente em main/tags, não neste branch; usar workflow_dispatch. O conector ChatGPT disponível nesta sessão não oferece ação de dispatch de nova execução, somente leitura e rerun de jobs existentes. Não reexecutar build antigo como se validasse HEAD novo.
3. Conferir relatórios, inclusive T05, A7b, A8/A8b, A9 e U0–U8. Não publicar 0.1.5 até evidência de build e testes correspondentes. Não reconstruir 0.1.4 sem motivo.
4. Solicitar somente os testes físicos pendentes (UAC, bloqueio, login, reinício, P2P/Relay em redes distintas, chamadas longas e Android real). Preservar logs. Sem testes em equipamento clínico em uso.
5. Assinatura e distribuição oficial Android/Windows: tratar como pendências separadas; sem pagamentos ou envio de segredos por chat.

**Limites atuais:** acesso GitHub confirmado; sem acesso operacional verificado à VPS/PC nesta sessão. Não houve alteração na VPS, merge em main, publicação ou pagamento. Atualizar este histórico após cada bloco de trabalho e registrar o SHA testado, não apenas a versão nominal.


## 13/12/2026 — continuidade assumida a pedido do responsável

**Autor:** ChatGPT. Wellington confirmou que o ChatGPT assume até o retorno do Claude.

- Rechecagem: CI 49140636987 ainda em execução; verificações, servidores Linux e geração de bridge aprovados; compilação Windows ainda em andamento. Não há nova release confirmada nesta consulta.
- Commit [dba43d0](https://github.com/well498/unitech-remote-rustdesk/commit/dba43d0018d7267131cf461db85eb56f8d0c9aef): roteiro físico corrigido para preservar os logs originais, distinguir perfis LocalSystem/LocalService, registrar a versão e evitar exposição de registros sensíveis. A desinstalação Android passou a ser condicionada ao conflito de assinatura, com aviso de perda de dados. Gravação verificada por releitura; alteração exclusivamente documental.
- Supervisão horária temporária criada no ChatGPT, com notificação somente de mudanças relevantes ou intervenção necessária. Escopo: CI, correções pontuais com evidência, registro de continuidade. Sem publicação, merge para main, alterações na VPS, contratações, manipulação de segredos ou novos recursos. Ao retorno do Claude, interromper alterações e desativar a supervisão mediante comunicação do responsável.
- Bloqueio permanece: o CI que está em andamento não testa o HEAD posterior, e o conector desta sessão não oferece workflow_dispatch. Não afirmar que uma nova compilação foi iniciada. Próximo passo: analisar o resultado e validar o HEAD por uma nova execução autorizada, sem duplicar trabalhos.

## 13/12/2026 — supervisão: diagnóstico Windows aprovado no CI

**Autor:** ChatGPT. HEAD antes da consulta: `81f20f7d2920342f9a08289a783835c313308733`. Nenhuma indicação de retorno do Claude nos commits posteriores à transferência.

- [Execução 49140636987](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49140636987) concluída com sucesso no commit `d89e453d0ceb0ff9a6ccf222b0b66a1135f7929c`; dez jobs aprovados, publicação ignorada. Nenhum build posterior encontrado nesta consulta.
- [Log do áudio](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49140636987/job/151210350276): A7b aprovado com continuidade após 20 s, A8/A8b aprovados (A8b por registro), A9 aprovado com 13 registros, todos identificando o dispositivo efetivamente capturado, 2 registros de mudo e zero inconclusivos. Áudio virtual, não teste físico nem prova da causa raiz da falha intermitente.
- [Log Windows](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49140636987/job/151210350285): 20 verificações obrigatórias aprovadas incluindo T05 e P1–P4; T06 e T17 inconclusivos, exigem teste físico. Protocolo servidor 9/9. [Atualização MSI](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49140636987/job/151210350277): U0–U8 aprovados a partir de 0.1.2 e 0.1.3.
- Commit [fdb07c0](https://github.com/well498/unitech-remote-rustdesk/commit/fdb07c0e971d662398774296bb07dc521fdc9737) atualiza PENDENCIAS.md com a evidência e instruções para validar o HEAD atual. Sem alteração funcional.
- **Bloqueio:** a execução concluída antecede os commits de endurecimento dos gates. O conector não oferece dispatch novo. Solicitar ao responsável que inicie ambos os workflows em `fix/android-play-protect`, com run-tests marcado, reuse-run-id vazio e no Windows publish-tag e IDs Android vazios. Não reexecutar o build antigo como se validasse o HEAD. Verificar SHA de cada execução. Antes de eventual release conjunta, resolver versionamento Android (workflow ainda declara 0.1.4-alpha / 104); não alterar sem necessidade estabelecida. Nenhuma release, merge, modificação de VPS, segredo ou pagamento.

## 13/12/2026 — ChatGPT Work • nova regressão Windows e Android

- Revisei os cinco documentos de continuidade, os workflows e o histórico de CI. Sem dispatch prévio no SHA `a3051acb0fa5e4ee6aa7e1ed4c27774f59c1447a`. Disparei no Chrome, em `fix/android-play-protect`, [Windows 48](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49158854418) e [Android 14](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49158889560). Testes marcados, todos os demais campos vazios.
- GitHub Actions retornou ambos em andamento na consulta pelo SHA acima. Checkout inicial aprovado nos dois. Não duplicar disparos. Este registro altera apenas unitech/docs/HISTORICO-CONTINUIDADE.md e é posterior ao SHA da execução.
- Aguardar resultados, conferir jobs, assinaturas e artefatos antes dos testes físicos. Android ainda declara 0.1.4-alpha (104). A aprovação física anterior continua restrita à 0.1.3 em LAN. Sem publicação ou mudança funcional.

## 13/12/2026 — ChatGPT Work • retomada do Android 14

- Registro anterior em 4563ca2. No SHA a3051ac, [job ARM64 151225086501](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49158889560/job/151225086501), etapa 12, curl HTTP 403 ao buscar xiph/opus v1.5.2 para opus:x64-linux via vcpkg. ARM32 e x64 aprovados, universal e emulador omitidos na primeira tentativa.
- Solicitei apenas a repetição de jobs com falha da execução 49158889560. GitHub confirmou ARM64 na fila. Windows 49158854418 em compilação. Aguardar e verificar dependentes antes de aprovar. Apenas este histórico modificado, sem alteração de dependências ou áudio.

## 13/12/2026 — ChatGPT Work • resultados e correções de CI

- Após d20a587, verifiquei o SHA a3051acb0fa5e4ee6aa7e1ed4c27774f59c1447a nos artefatos de ambas as execuções. [Android 14](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49158889560) aprovado após retomada, 7 jobs. Emulador x64 151244909102 aprovado. Universal 151244909110, [artefato Suporte](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49158889560/artifacts/16698526520), APK SHA-256 a7e78b191f84d8b5128c1720cdf2e5f1aa6f716c1c0b58bc7d39e60bd676b478 conforme log. Chave de depuração, somente teste interno, versão 0.1.4-alpha/104. F1–F9 físicos pendentes.
- [Windows 48](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49158854418) reprovado. Build aprovado, job 151245690879 sem falha obrigatória, P1–P4 aprovados inclusive recuperação com ID preservado. T06 e T17 inconclusivos. Atualização 151245690937 e voz 151245690949 pararam com ParserError / TerminatorExpectedAtEndOfString antes dos testes. Windows PowerShell interpretou o Ó de OBRIGATÓRIOS como sequência com aspas.
- bad84f0 (unitech/ci/e2e-upgrade-windows.ps1) e 32d8edc (unitech/ci/e2e-audio-windows.ps1) deixam apenas a mensagem final de reprovação em ASCII. Releitura confirmou alterações exatas, sem alterar critérios, motor ou binários. Registro em unitech/docs/HISTORICO-CONTINUIDADE.md. Sem validação dinâmica da correção ainda.
- Chrome indisponível após desconexão. Ao retomar, verificar execuções concorrentes e disparar apenas Windows na branch corrigida com run-tests marcado, reuse-run-id 49158854418 para validar os mesmos binários com scripts novos, publicação e IDs Android vazios. Distinguir SHA dos scripts do SHA dos artefatos. Não repetir jobs antigos com scripts defeituosos. Conferir atualização e áudio antes de entregar Windows. Sem release.

## 13/12/2026 — ChatGPT Work • teste do proprietário e Windows 49

- Relato positivo do app registrado em HOMOLOGACAO-FISICA-RESULTADOS.md (45a1e317fec58e95a2dbd67ebba8b08207e62dab). F1–F9 sem detalhamento.
- Após confirmar ausência de execução concorrente, iniciei [Windows 49](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49169177675) no Chrome com testes marcados, sem publicação. Scripts 9abf809705bd2c3fe788f0447bb4fa989e3c124d, binários de 49158854418 (a3051ac), artefato 16698196415. Aguardar atualização, voz e homologação antes da entrega. Apenas documentação alterada neste registro.

## 13/12/2026 — ChatGPT Work • Windows 49 aprovado no CI

- Seguimento de 2784a79. [Execução 49169177675](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49169177675) success. Os três logs confirmam scripts 9abf809 e SHA-256 do ZIP 412d0a4b6e929e111d1d88cfce3654cde2b28bd0135ffca1d6e3bd515180ad83 do [pacote Windows 48](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49158854418/artifacts/16698196415), binários a3051ac.
- Job 151255714974 aprovou 20 verificações, inclusive P1–P4. T06 (aceite) e T17 (relay) inconclusivos. Voz 151255715246 aprovou 11 verificações incluindo A7b/A8/A8b/A9. Atualização 151255715295 aprovou U0–U8 de 0.1.2 e 0.1.3. Correções de sintaxe validadas.
- Entrega para teste interno, sem assinatura comercial ou release. Aguardar teste físico do MSI em dois PCs, UAC, bloqueio, reinício, pré-login, redes distintas e voz prolongada. Somente HISTORICO-CONTINUIDADE.md alterado nesta etapa.


## 13/12/2026 — confirmação funcional do proprietário (22h18, Brasília)

Wellington confirmou expressamente que todas as oito funcionalidades enumeradas pelo ChatGPT funcionaram: conexão Windows entre computadores; conexão entre redes diferentes; acesso pelo Android; voz e microfone nos dois sentidos; reprodução do áudio remoto; transferência de arquivos; reconexão após reiniciar; atualização sem perder o ID. Resultado: aprovado por relato do proprietário para esses cenários. Versões instaladas, hashes, aparelhos, duração das chamadas e transporte P2P/relay não foram informados; não inferir aprovação de UAC, pré-login, Play Protect ou de todos os casos F1–F9. Causa raiz da antiga intermitência de áudio não comprovada. Não repetir os oito testes por rotina; confirmar apenas evidências específicas restantes antes de liberação comercial. Nenhuma alteração funcional, release ou mudança de infraestrutura autorizada nesta etapa.


## 14/12/2026 — incompatibilidade do instalador em computador de cliente

**Autor:** ChatGPT. Wellington apresentou foto do Windows Installer com mensagem equivalente a ERROR_INSTALL_PLATFORM_UNSUPPORTED (1633). Hipótese principal: MSI x64 em Windows x86; edição, arquitetura e nome do arquivo ainda precisam de confirmação via msinfo32/Propriedades do sistema. Não confundir hipótese com confirmação. A interface lembra Windows 7, sem versão comprovada.

- Conferi releases até v0.1.4-alpha e workflow UNITECH Windows: somente cliente x86_64, nenhum instalador/portátil Windows x86 publicado. O build 49169177675 aprovado é Windows x64; Android arm32 não serve para Windows.
- O upstream preservado em .github/upstream-workflows/flutter-build.yml contém build-for-windows-sciter com i686-pc-windows-msvc e x86-windows-static. É ponto de partida para estudar compatibilidade Windows 32 bits, não comprovação de que a personalização UNITECH (incluindo controles de servidor e avisos de áudio) funcione nesse frontend. Validar compatibilidade com a versão exata do Windows e dependências, licenças e segurança, antes de disponibilizar qualquer executável. Não apenas alterar arquitetura do MSI.
- Próximo passo: confirmar arquitetura/versão do sistema no cliente e preparar build x86 separado se necessário, preservando x64, Android e VPS. Sem modificar o equipamento clínico em atendimento, atualizar Windows ou desabilitar segurança. Nenhum binário x86 compilado/publicado nesta etapa; conector atual não oferece dispatch novo. Não apresentar arquivo x64 como solução.

### Confirmação da arquitetura — 14/12/2026

Foto de msinfo32 confirma Windows 7 Enterprise SP1 (7601), sistema x86, Dell OptiPlex 990, i3-2100 (CPU capaz de 64 bits), 8 GB instalados / 3,16 GB utilizáveis. Incompatibilidade do MSI x64 confirmada como explicação do erro. Requisito x86 registrado em PENDENCIAS.md no commit e8add55c774c5dc8478e25ab1cf1c954ef027916. Windows 7 sem suporte regular de segurança: não enfraquecer proteções nem expor equipamento legado; homologar em ambiente isolado, verificar execução real, autenticação, servidor próprio e funcionalidades antes de uso autorizado. Nenhuma compilação ou mudança funcional executada nesta etapa.

### 14/12/2026 — requisito adicional: Windows XP x86 e x64

Wellington confirmou que também possui sistemas de clientes em Windows XP 32 e 64 bits. Requisito registrado em PENDENCIAS.md, commit 80d2dda58e0fc1948269abf7d678c3b3e120670c. O alvo x86 de Windows 7 não implica suporte a XP: Rust e dependências modernas têm requisitos de SO diferentes; ver https://blog.rust-lang.org/2024/02/26/Windows-7.html e https://github.com/rustdesk/rustdesk/issues/78. XP permanece estudo separado, com SP3 x86 e SP2 x64 como alvos iniciais a confirmar. Prioridade operacional: resolver Windows 7 x86 primeiro, preservar cliente moderno, avaliar viabilidade de XP em laboratório sem reduzir criptografia/autenticação nem expor sistemas legados; se inviável, estudar KVM/gateway moderno isolado. Sem build, publicação, alterações funcionais ou VPS nesta etapa.

### 14/12/2026 — início independente da compatibilidade Legacy (ChatGPT)

Wellington perguntou se é possível iniciar sem Claude. Criei branch isolada [feat/legacy-windows-x86](https://github.com/well498/unitech-remote-rustdesk/tree/feat/legacy-windows-x86) a partir de 92f9ee6b37eb3636428d85c043f862543fb0ca92. Commit [17e0398](https://github.com/well498/unitech-remote-rustdesk/commit/17e0398af916c2995820fba7954c05b1b147bb88) adiciona somente .github/workflows/unitech-legacy-x86-probe.yml: prova de compilação Sciter/i686 baseada no upstream preservado, toolchain e Sciter fixados, vcpkg x86, configuração pública UNITECH, verificação PE32 e SHA-256. Gera apenas evidências, não instalador ou release. Releitura do arquivo idêntica ao conteúdo enviado. O workflow foi configurado para push restrito ao próprio arquivo e branch; consulta de Actions imediatamente após gravação retornou zero execuções. Não declarar CI iniciado até obter ID. Próxima ação: verificar se o push disparou CI; se não, usar Work para iniciar execução autorizada do commit exato, sem merge nem alterar workflow de produção. Se falhar, examinar logs e corrigir pontualmente. Se compilar, verificar APIs/imports, dependências/licenças, identidade e bloqueio de servidor no Sciter, consentimento e comportamento real em VM Win7 SP1 x86 isolada antes de gerar artefato para uso. XP x86/x64 continua estudo separado; compilação PE32 não prova compatibilidade com XP ou Win7. Sem alterações na VPS, binário moderno, Android, main, release, segredos ou contratação.

**Confirmação posterior:** [execução 49335859147](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49335859147) encontrada em andamento, SHA exato 17e0398af916c2995820fba7954c05b1b147bb88, branch Legacy. Push disparou o CI; não iniciar duplicado. Resultado ainda pendente.

### 14/12/2026 — primeira compilação x86 aprovada; preparação de laboratório

- [CI 49335859147](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49335859147) concluído com sucesso, SHA 17e0398af916c2995820fba7954c05b1b147bb88, job 151817369517: checkout, LLVM x86, Rust 1.75 nightly i686, vcpkg x86, compilação Sciter, verificação PE32 e hash aprovados. Logs confirmam rustdesk.exe SHA256 38c9070f9e75d18b81b8a7d722d7bf0922c7d965481256175e9a884c63ff9603 e sciter.dll SHA256 285f3e6a051a7c61845cd7e4d2120781b6bdf411239f70a85c65b38a52d38f28. Artefato 16784723700 contém somente evidências, não binários. Não é teste Windows 7/XP.
- Revisão estática: src/common.rs load_custom_client chama apply_builtin_config; src/ui/index.tis usa hide-server-settings para ocultar opção ID/Relay. Isso é indício de reaproveitamento da política; não comprova comportamento real, identidade comercial, segurança ou paridade funcional do Sciter.
- [Commit 7681835](https://github.com/well498/unitech-remote-rustdesk/commit/7681835d965aca43631a62704d5d4b8484ca4f75), apenas branch feat/legacy-windows-x86: adicionada coleta de imports PE com llvm-readobj e retenção de EXE/DLL, hashes e avisos para laboratório isolado, sem publicar release ou MSI. Releitura exata confirmada. Recompilação necessária pois primeiro CI reteve somente evidências. Nova execução 49383127691, estado in_progress, SHA 7681835d965aca43631a62704d5d4b8484ca4f75.
- Próximo: analisar inventário de APIs/DLLs e licenças, testar execução em VM Windows 7 SP1 x86 isolada com servidor de teste autorizado, depois funções e segurança; só após aprovação preparar instalador. XP segue investigação separada. Não instalar artefato experimental em cliente/equipamento clínico. Sem alterações em código moderno, Android, VPS, main, motor, segredos ou despesas contratadas.

### 14/12/2026 — pacote x86 de laboratório gerado e conferido

- CI [49383127691](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49383127691), SHA 7681835d965aca43631a62704d5d4b8484ca4f75, job 151986879568: sucesso em todas as etapas, inclusive inventário de imports e empacotamento. [Pacote LAB](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49383127691/artifacts/16809731166), 19.277.630 bytes, expira 21/12/2026; [evidências](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49383127691/artifacts/16809731176). Ambos baixados e inspecionados localmente; CRC do ZIP íntegro, digest ZIP 2dec0c042b756f05b403f3705c84de9cab74a2df762e6f58d9293013c0f997b2 confere com o GitHub. SHA256 EXE 0010cfe4508ee50ce9ed14166b57a0b7dc060158464cf75b800d9f7bfa798c79; DLL 285f3e6a051a7c61845cd7e4d2120781b6bdf411239f70a85c65b38a52d38f28. Ambos conferidos contra SHA256SUMS; arquitetura I386/PE32 confirmada por leitura binária. Não executar em cliente/produção.
- Inventário confirma EXE OS/subsystem 6.0, DLL Sciter 5.1. EXE importa diretamente bcrypt.dll (BCryptGenRandom), d3d11.dll (D3D11CreateDevice), dxgi.dll, dwmapi.dll e outras APIs posteriores a XP. Referências Microsoft: https://learn.microsoft.com/en-us/windows/win32/api/bcrypt/nf-bcrypt-bcryptgenrandom e https://learn.microsoft.com/en-us/windows/win32/api/d3d11/nf-d3d11-d3d11createdevice . Bloqueio comprovado para XP nativo deste candidato; Sciter 5.1 não torna o EXE compatível. Não alterar somente o PE, copiar DLLs de terceiros ou rebaixar criptografia. Win7 SP1 permanece candidato sem teste de execução; inventário não constitui auditoria exaustiva de compatibilidade.
- PENDENCIAS.md atualizado em 1a1d3671924a6f928216c00966e3627b2f8eb1d2. Próximo passo real: VM Win7 SP1 x86 isolada, snapshot, extrair ZIP, executar EXE com DLL no mesmo diretório, observar inicialização/erros, sem internet ou conexão à produção. Após revisão de licenças e dependências, usar servidor de teste autorizado e homologar autenticação, consentimento, rede, teclado/mouse, voz e arquivos, serviço/instalação em etapa posterior. Sem acesso verificado a VM Windows nesta sessão, não foi executado. Nenhum novo build necessário antes de observar o resultado do candidato. Não publicar release, mudar VPS, main, motor de áudio nem branch moderna funcional.
