# Identidade visual — UNITECH Remote

**Situação: MARCA OFICIAL UNITECH BRASIL** (pacote `UNITECH_BRASIL_Identidade_Visual.zip`,
recebido em 11/12/2026). Arquivos de origem em `oficial/`:

- `UNITECH_Logo_Horizontal_Negativa.svg` / `_2040x760.png` — logotipo horizontal negativo
- `UNITECH_Portal_Tokens.json` — cores e tipografia institucionais

Todos os arquivos usados pelo aplicativo são gerados por `gerar_marca.py` a partir do SVG oficial
(símbolo e logotipo sem alteração de desenho). Para atualizar, substitua os arquivos em `oficial/`
e execute `python3 unitech/branding/gerar_marca.py`.

**Derivação a aprovar:** o pacote traz só o logotipo negativo (branco). Para o tema claro do
aplicativo foi gerada uma versão positiva trocando o branco pelo marinho `#0B1F3A`. Se existir
uma versão positiva oficial, basta colocá-la em `flutter/assets/logo.png`.

| Arquivo gerado | Uso | Formato |
|---|---|---|
| `res/icon.ico` | Ícone do executável/instalador | ICO 16–256 px |
| `flutter/windows/runner/resources/app_icon.ico` | Ícone embutido no `UNITECH-Remote.exe` | ICO 16–256 px |
| `flutter/assets/icon.ico` | Atalhos (Menu Iniciar/Área de Trabalho) | ICO 16–256 px |
| `res/tray-icon.ico` | Bandeja do sistema | ICO 16–48 px |
| `flutter/assets/icon.svg`, `flutter/assets/icon.png` | Ícone dentro da interface | SVG / PNG 512 px |
| `flutter/assets/logo.png` / `logo_dark.png` | Logotipo da tela principal (tema claro/escuro) | PNG transparente |
| `res/icon.png`, `res/32x32.png`, `res/64x64.png`, `res/128x128*.png`, `res/scalable.svg` | Ícones genéricos | PNG / SVG |
| `res/msi/Package/Resources/WixUIBannerBmp.bmp`, `WixUIDialogBmp.bmp` | Instalador MSI | BMP 493×58 / 493×312 |

Ícone do aplicativo: símbolo oficial sobre quadrado arredondado marinho `#0B1F3A`, com área de
proteção de 25% da altura do símbolo (regra do arquivo de tokens).

Cores na interface (`flutter/lib/common.dart`, classe `MyTheme`): botões e destaques
`#075985` (token "informacao"), ID em ciano `#1EA7E1`. Tipografia institucional (Sora/Inter) não
foi aplicada para não alterar a fonte do motor de interface original — ver `docs/PENDENCIAS.md`.
