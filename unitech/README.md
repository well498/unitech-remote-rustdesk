# UNITECH Remote

**Versão atual: 0.1.0-alpha (homologação).** Executáveis não assinados digitalmente.

Software de acesso remoto da **UNITECH BRASIL**, baseado no código-fonte oficial do
[RustDesk](https://github.com/rustdesk/rustdesk) e do
[rustdesk-server](https://github.com/rustdesk/rustdesk-server), com servidor próprio (HBBS + HBBR).

Escopo: conexão por ID e senha, autorização de acesso, teclado e mouse, visualização de tela,
transferência de arquivos, acesso não supervisionado com senha permanente, início automático com
o Windows, comunicação criptografada, instalador EXE/MSI e versão portátil, Windows 10 e 11.
Todos esses recursos já existem no motor original do RustDesk e são preservados sem alteração.

## Origem do código

| Componente | Projeto original | Versão | Commit |
|---|---|---|---|
| Cliente (raiz do repositório) | rustdesk/rustdesk | 1.5.4 (05/12/2026) | `244a2dc3e66453747902824b618f5a73dfd17d80` |
| `libs/hbb_common` do cliente | rustdesk/hbb_common | — | `4aa4ed26519b15ede45ca3fa5b955c687b4cd3ae` |
| Servidor (`server/`) | rustdesk/rustdesk-server | 1.1.16 (21/07/2026) | `73523b31cfd25d77dee862e6fc9f5e1fb5e485ef` |
| `server/libs/hbb_common` | rustdesk/hbb_common | — | `83419b6549636ee39dacef7776c473f5802e08d6` |

A versão 1.5.5 do RustDesk (08/12/2026) foi descartada por ainda estar marcada como pré-lançamento.
O primeiro commit do repositório (`ba94b0a`) contém esses fontes **sem nenhuma modificação**.

## Estrutura

```
/                         cliente RustDesk 1.5.4 com as modificações UNITECH (ver docs/MODIFICACOES.md)
├── src/unitech.rs        padrões UNITECH (servidor, idioma, interface simples, independência)
├── flutter/lib/unitech.dart  constantes do produto na interface
├── libs/hbb_common/      biblioteca comum (submódulo incorporado como arquivos)
├── server/               rustdesk-server 1.1.16 (sem consulta diária ao api.rustdesk.com)
├── unitech/
│   ├── branding/         marca PROVISÓRIA e gerador (substituível)
│   ├── ci/               testes Windows, verificação de independência, relatório de licenças
│   ├── docs/             manuais, homologação, comunicações externas, modificações, pendências
│   ├── legal/            NOTICE, texto de licença do instalador, leia-me da homologação
│   ├── server/           kit do servidor Linux (install.sh, homologacao.sh, systemd)
│   └── tests/            testes de protocolo do servidor
└── .github/
    ├── workflows/        unitech-windows.yml (build, testes, release), unitech-server.yml
    └── upstream-workflows/  workflows originais do RustDesk, desativados (referência)
```

## Documentação

| Documento | Conteúdo |
|---|---|
| [docs/MANUAL-INSTALACAO-SERVIDOR.md](docs/MANUAL-INSTALACAO-SERVIDOR.md) | Instalar o servidor (homologação rápida ou Mini PC) |
| [docs/TESTE-DOIS-COMPUTADORES.md](docs/TESTE-DOIS-COMPUTADORES.md) | Roteiro de teste de conexão entre dois PCs |
| [docs/HOMOLOGACAO.md](docs/HOMOLOGACAO.md) | Matriz de testes executados |
| [docs/COMUNICACOES-EXTERNAS.md](docs/COMUNICACOES-EXTERNAS.md) | Auditoria de comunicações externas |
| [docs/SERVIDOR-PADRAO.md](docs/SERVIDOR-PADRAO.md) | Gravar o servidor padrão no cliente |
| [docs/MODIFICACOES.md](docs/MODIFICACOES.md) | Modificações em relação ao RustDesk (AGPL) |
| [docs/PENDENCIAS.md](docs/PENDENCIAS.md) | Pendências |
| [legal/NOTICE.md](legal/NOTICE.md) | Avisos legais e licenças |

## Compilação automatizada (GitHub Actions)

- **UNITECH Remote - Windows x64** (`unitech-windows.yml`): derivado do build oficial do RustDesk
  (Flutter 3.24.5, Rust 1.75, vcpkg). Gera a pasta do aplicativo, o EXE autoextraível
  (portátil + instalação) e o MSI. Artefatos **não assinados** digitalmente.
- **UNITECH Remote - Servidor Linux** (`unitech-server.yml`): `hbbs`, `hbbr` e `rustdesk-utils`
  estáticos (musl) para x86_64 e ARM64, empacotados com o kit de instalação.

Os workflows originais do RustDesk foram movidos para `.github/upstream-workflows/` porque, ativos,
tentariam compilar todas as plataformas, assinar com chaves do RustDesk e publicar releases.

## Servidor no Mini PC

Ver [`server/README.md`](server/README.md).

## Licença

AGPL-3.0, a mesma do RustDesk (`LICENCE` e `server/LICENSE`). Obrigações principais: manter os
avisos de copyright e licença, disponibilizar o código-fonte correspondente a cada versão
distribuída (este repositório público cumpre isso) e identificar as modificações feitas.
"RustDesk" é marca dos seus autores; o produto distribuído usará o nome UNITECH Remote, mantendo
o crédito ao projeto original.
