# Pendências atuais — UNITECH Remote Suporte

## Continuidade da homologação — 13/12/2026

Escopo congelado: Windows e Android, acesso remoto convencional; **sem versão Web**, sem novas funcionalidades, sem alteração de VPS ou merge para main nesta etapa.

| Estado | Evidência |
|---|---|
| Última publicação | [v0.1.4-alpha](https://github.com/well498/unitech-remote-rustdesk/releases/tag/v0.1.4-alpha), somente homologação interna |
| Testes físicos positivos | [HOMOLOGACAO-FISICA-RESULTADOS.md](HOMOLOGACAO-FISICA-RESULTADOS.md): v0.1.3-alpha no computador técnico, em rede local |
| Áudio | Falha intermitente; voltou a funcionar sem reinstalação; causa raiz ainda não comprovada |
| Diagnóstico 0.1.5 | Em desenvolvimento, não publicado. [Execução 49140636987](https://github.com/well498/unitech-remote-rustdesk/actions/runs/49140636987) concluída com sucesso no SHA `d89e453`: A9 identifica dispositivo real, A7b/A8/A8b aprovados. T06 e T17 inconclusivos no cliente. Não equivale à aprovação das alterações posteriores de CI. |
| Infraestrutura | Servidor próprio na VPS, domínio e hardening documentados em [RELATORIO-SEGURANCA-v0.1.2.md](RELATORIO-SEGURANCA-v0.1.2.md); instalação de binários posteriores e limites atuais precisam de confirmação operacional, não inferir a partir da release. |

### Critérios de liberação e próximos passos

**Atualização 15/12/2026 (Claude):** lançador único implementado como candidato interno e motor legado x86 aprovado nos testes funcionais do CI (ver HISTORICO-CONTINUIDADE.md). Próximo bloqueio real: executar [TESTE-WINDOWS-LEGADO.md](TESTE-WINDOWS-LEGADO.md) em Windows 7 SP1 x86 e, depois, 7 x64, 8.1 e 10 x86. Android validado no HEAD exceto o APK universal (falha de rede corrigida com repetição; execução 49690846205).

- [ ] **Distribuição Windows única — requisito aprovado pelo proprietário:** entregar um único arquivo de entrada `UNITECH-Remote-Suporte.exe`, portátil com instalação opcional, inspirado na experiência do AnyDesk. O usuário não escolhe arquitetura. Avaliar bootstrapper Win32 x86 mínimo, compatível com os sistemas-alvo, que detecte versão/SP e arquitetura nativa (incluindo WOW64 e XP x64), selecione exclusivamente payload homologado e preserve autenticação, consentimento, servidor próprio, identidade, ID e atualização. Preferir pacote autocontido com verificação de integridade e autenticidade dos componentes, extração segura e falha explícita em SO não homologado; não baixar payload inseguro, não elevar privilégios sem consentimento nem carregar APIs ausentes. Matriz de laboratório: XP x86 SP3/x64 SP2, 7 SP1 x86/x64, 8.1 x86/x64, 10 x86/x64, 11 x64. Implementar primeiro a seleção e empacotamento para alvos comprovados, sem substituir versões funcionais. XP nativo continua condicionado à viabilidade, não inferir compatibilidade pelo launcher. Sem publicação antes da homologação e autorização.
- [ ] Windows XP x86 e x64 — estudo de viabilidade: Wellington confirmou em 14/12/2026 que atende equipamentos com ambas as arquiteturas. Alvos iniciais para laboratório: XP Professional SP3 x86 e XP Professional x64 Edition SP2 (confirmar edições/SP reais). Avaliar separadamente do Windows 7: toolchain, APIs Win32, dependências, captura de tela, serviço, autenticação, criptografia e interoperabilidade com o servidor próprio. Não prometer compatibilidade do RustDesk atual, rebaixar segurança ou expor XP à internet. Se cliente nativo não for viável com segurança, avaliar KVM externo ou gateway de suporte em sistema moderno isolado, sem mudar a VPS. Nenhum executável XP homologado. Auditoria do candidato Win7 (49383127691) confirma importações estáticas de bcrypt.dll/BCryptGenRandom e d3d11.dll/D3D11CreateDevice, indisponíveis nativamente no XP, e cabeçalhos EXE OS/subsystem 6.0; não basta alterar o MSI ou o cabeçalho PE. Tratar XP como alvo separado.
- [ ] Compatibilidade Windows x86: confirmado em captura de msinfo32 do cliente em 14/12/2026, Windows 7 Enterprise SP1 (7601), Dell OptiPlex 990, Core i3-2100, 8 GB instalados / 3,16 GB utilizáveis pelo sistema. MSI x64 recusado. Preparar e homologar cliente x86 separado (Sciter do upstream como candidato), sem alterar Windows do equipamento, sem reduzir proteções do servidor ou afetar builds x64/Android. Testes em VM Windows 7 SP1 x86 isolada, depois bancada autorizada fora de atendimento clínico. Windows XP não faz parte desta aprovação. Compilação PE32 aprovada e pacote experimental EXE/DLL preservado na execução 49383127691 (artefato 16809731166); hashes verificados. Não é instalador nem cliente homologado. Candidato personalizado posterior: CI 49396333811, artefato 16813876025, verificações estáticas de marca aprovadas. Próximo bloqueio: executar esse candidato em VM Win7 SP1 x86 isolada, validar inicialização, políticas e funcionalidades.
- [x] Conferir execução 49140636987 e logs Windows, áudio e atualização do SHA `d89e453`; sucesso do CI confirmado, T06 e T17 permanecem físicos.
- [ ] Executar CI Windows e Android no HEAD atualizado de `fix/android-play-protect`, que inclui gates de regressão posteriores. O conector não oferece dispatch novo: iniciar pela aba Actions com `run-tests` marcado, `reuse-run-id` vazio, e no Windows `publish-tag` e IDs Android vazios. Não publicar. Conferir o SHA resultante.
- [ ] Antes de eventual publicação conjunta 0.1.5, verificar versionamento Android: o workflow ainda declara VERSION 0.1.4-alpha e VERSION_CODE 104; não rotular esses APKs como 0.1.5 sem decisão e validação correspondentes.
- [x] Registrar o relato do responsável: acesso remoto, vídeo, voz, texto, transferência de arquivos, copiar e colar funcionaram. A versão identificada no técnico foi 0.1.3; não transferir automaticamente a aprovação para 0.1.4/0.1.5. O registro chama vídeo de imagem da tela; confirmar separadamente se houve chamada por câmera, caso essa função seja alegada.
- [ ] Repetir os testes em redes diferentes (identificar P2P/Relay), chamadas de pelo menos 10 minutos e demais cenários físicos do roteiro. Preservar os logs originais antes de renomear/copiar; não apagar evidências.
- [ ] Homologar UAC, usuário padrão, bloqueio, logoff, troca de usuário e acesso após reinicialização em máquinas de teste, não em equipamentos clínicos em operação.
- [ ] Android: instalar e testar a variante Suporte no aparelho real, com Play Protect ativo; confirmar controle de Windows, voz e demais funções. Assinatura definitiva e verificação do desenvolvedor ainda pendentes; não distribuir APK de depuração a clientes.
- [ ] Assinatura Windows e revisão dos riscos de segurança restantes antes de distribuição comercial; nenhuma aquisição sem autorização.
- [ ] Verificar evidências e decisão do responsável antes de publicar nova versão ou integrar a main. Não considerar a causa do áudio corrigida apenas pelo aviso ou por um teste automatizado.

Referências: [REGRESSAO-OBRIGATORIA.md](REGRESSAO-OBRIGATORIA.md), [HOMOLOGACAO-FISICA-v0.1.4.md](HOMOLOGACAO-FISICA-v0.1.4.md), [DIAGNOSTICO-AUDIO.md](DIAGNOSTICO-AUDIO.md), [ASSINATURA-ANDROID.md](ASSINATURA-ANDROID.md).



## 13/12/2026 — confirmação funcional do proprietário (22h18, Brasília)

Wellington confirmou expressamente que todas as oito funcionalidades enumeradas pelo ChatGPT funcionaram: conexão Windows entre computadores; conexão entre redes diferentes; acesso pelo Android; voz e microfone nos dois sentidos; reprodução do áudio remoto; transferência de arquivos; reconexão após reiniciar; atualização sem perder o ID. Resultado: aprovado por relato do proprietário para esses cenários. Versões instaladas, hashes, aparelhos, duração das chamadas e transporte P2P/relay não foram informados; não inferir aprovação de UAC, pré-login, Play Protect ou de todos os casos F1–F9. Causa raiz da antiga intermitência de áudio não comprovada. Não repetir os oito testes por rotina; confirmar apenas evidências específicas restantes antes de liberação comercial. Nenhuma alteração funcional, release ou mudança de infraestrutura autorizada nesta etapa.

## Histórico — mantido para rastreabilidade

Os itens abaixo representam o estado inicial de 11–12/12 e não devem ser interpretados como pendências atuais (em particular a implantação em Mini PC, substituída pela VPS).

# Pendências — UNITECH Remote

Situação na versão **0.1.0-alpha** (11/12/2026). A versão comercial só será liberada após testes
reais de acesso remoto entre computadores em redes diferentes.

## Bloqueiam a versão comercial

| # | Pendência | Como resolver |
|---|---|---|
| B1 | Testes manuais entre **dois computadores em redes diferentes** (itens marcados "MANUAL" em `HOMOLOGACAO.md`): teclado/mouse, aceite e recusa, reconexão, acesso não supervisionado na tela de bloqueio, reinício do Windows | Roteiro `TESTE-DOIS-COMPUTADORES.md` |
| B2 | **Relay não comprovado automaticamente.** Em máquina única o cliente estabelece antes a conexão direta local e a sessão via relay forçado é encerrada; o HBBR aceita a chave correta (verificação 8) e os dois lados chegam a ele. Precisa ser confirmado entre redes diferentes (cenário em que o relay é usado de fato) | Item 15 do roteiro, com o servidor acessível pela internet |
| B3 | Servidor definitivo (Mini PC): endereço IP fixo/DNS, portas no roteador (TCP 21115–21117, UDP 21116) e backup da chave | `MANUAL-INSTALACAO-SERVIDOR.md` |
| B4 | Gravar o servidor padrão no cliente (variáveis do repositório) e gerar nova versão | `SERVIDOR-PADRAO.md` |
| B5 | Certificado de assinatura de código (Authenticode) — executáveis atuais **não assinados** | Adquirir certificado; incluir etapa de assinatura no workflow |

## Ajustes menores

| # | Pendência |
|---|---|
| A1 | Logotipo positivo derivado (branco → marinho) em uso provisório autorizado; substituir se houver versão positiva oficial |
| A2 | Assistente do instalador MSI em inglês (textos do WiX); a aplicação já abre em português |
| A3 | Versão numérica do MSI/EXE segue a do motor (1.5.4); a versão do produto (0.1.0-alpha) aparece na tela "Sobre" e na release. Definir esquema de versão antes de publicar atualizações por MSI |
| A4 | Links "Site"/"Política de privacidade" da tela "Sobre" apontam para rustdesk.com (créditos do projeto original); avaliar link próprio de privacidade da UNITECH |
| A5 | Caso residual de DNS `*.nip.io` em redes somente IPv6 (ver `COMUNICACOES-EXTERNAS.md`) |
| A6 | Build ARM64 do cliente Windows fora do escopo inicial |

## Resolvido nesta etapa

- As 2 "falhas de DNS" da etapa 1 eram do ambiente isolado: com DNS disponível, a `hbb_common`
  passa 110/110 (GitHub Actions).
- Ordem de inicialização do servidor: o HBBR agora só inicia depois que o HBBS gerou a chave
  (proteção contra chaves divergentes na primeira execução; nova verificação 8 no teste).

## Situação em 12/12/2026 (0.1.1-alpha)
Concluído e comprovado por testes automatizados: servidor na VPS pela internet (9/9, inclui relay
completo), firewalls (UFW e Hostinger) somente com 21115–21117/tcp e 21116/udp, cliente com
servidor e chave embutidos (C0), correção do chat de voz (aviso de microfone bloqueado; voz nos
dois sentidos por contadores). Pré-release: https://github.com/well498/unitech-remote-rustdesk/releases/tag/v0.1.1-alpha
(executáveis do build 49030545962, testados na execução 49037754665).

Pendente (depende do responsável):
1. Teste físico com dois computadores em redes diferentes, incluindo **voz audível nos dois
   sentidos** (`TESTE-FISICO-v0.1.1.md`). O projeto não está concluído antes disso.
2. Após aprovação física: incorporar o ramo `fix/chat-voz-e-vps` ao `main`.
3. Executáveis não assinados (certificado não adquirido, por decisão do responsável).
