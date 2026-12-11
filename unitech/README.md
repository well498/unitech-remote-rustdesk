# UNITECH Remote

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
/                         cliente RustDesk 1.5.4 (original)
├── libs/hbb_common/      biblioteca comum (submódulo incorporado como arquivos)
├── server/               rustdesk-server 1.1.16 (original)
├── unitech/
│   ├── README.md         este arquivo
│   ├── docs/             mapa de identidade visual, homologação, pendências
│   ├── server/           kit de instalação do servidor no Mini PC Linux (systemd)
│   └── tests/            teste de integração do servidor (registro de ID)
└── .github/
    ├── workflows/        unitech-windows.yml, unitech-server.yml (+ 2 reutilizáveis do upstream)
    └── upstream-workflows/  workflows originais do RustDesk, desativados (apenas referência)
```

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
