# Pendências — UNITECH Remote

Situação ao final da etapa 1 (10/12/2026).

## Dependem da UNITECH

| # | Pendência | Por quê |
|---|---|---|
| P1 | Artes da marca: logotipo SVG (ou PNG ≥ 1024 px transparente), versões clara/escura, ícone quadrado, cores institucionais em HEX | Necessárias para a etapa 2 (ver `MAPA-IDENTIDADE-VISUAL.md`) |
| P2 | Endereço definitivo do servidor (IP fixo local e/ou nome DNS público) e arquitetura do Mini PC (x86_64 ou ARM64) | Será gravado como servidor padrão no cliente |
| P3 | Instalar o servidor no Mini PC com `unitech/server/install.sh` e informar a chave pública gerada | A chave é gravada no cliente na etapa 2; o arquivo `id_ed25519` deve ir para backup |
| P4 | Redirecionamento de portas no roteador (TCP 21115–21117, UDP 21116) se houver acesso pela internet | Sem isso só funciona na rede local |
| P5 | Duas máquinas de homologação (Windows 10 e Windows 11) | Roteiro manual em `HOMOLOGACAO.md` |
| P6 | Certificado de assinatura de código (Authenticode), opcional mas recomendado | Executáveis não assinados geram alerta do SmartScreen/antivírus |

## Técnicas (próximas etapas)

| # | Pendência |
|---|---|
| T1 | Etapa 2: aplicar nome, ícones, logotipos, cores e servidor/chave padrão (somente arquivos do mapa) |
| T2 | Executar o roteiro de homologação manual no Windows 10 e 11 com os artefatos do Actions |
| T3 | O `hbbs` original consulta `api.rustdesk.com` uma vez por dia apenas para registrar no log se há versão nova. Sem efeito funcional; pode ser bloqueado no firewall ou desativado com ajuste mínimo na etapa 2, se desejado |
| T4 | Publicação de versões (GitHub Releases) a partir de tags `v*` — o workflow hoje só gera artefatos (retenção de 90 dias) |
| T5 | Build ARM64 do cliente Windows não incluído (fora do escopo inicial Windows 10/11 x64) |

## Limitações do ambiente de desenvolvimento (não afetam o produto)

- O cliente completo não compila neste ambiente isolado: uma dependência (`libwebm`) é baixada de
  `chromium.googlesource.com`, host bloqueado aqui. A compilação do cliente é feita no GitHub Actions.
- Dois testes da `hbb_common` (`test_nat64`, `test_test_if_valid_server`) exigem resolver DNS de
  sites externos e falham apenas por isso; os outros 108 passam.
- Os artefatos do Actions não podem ser baixados a partir deste ambiente; devem ser baixados pela
  página do repositório (Actions → execução → Artifacts).
