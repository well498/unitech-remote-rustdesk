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
