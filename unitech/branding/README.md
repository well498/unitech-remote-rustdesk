# Identidade visual — UNITECH Remote

**Situação: MARCA PROVISÓRIA.** Os arquivos abaixo foram gerados por
`gerar_marca_provisoria.py` (símbolo "U" azul com ponto ciano e o texto "marca provisória" no
logotipo). Substitua-os pelas artes oficiais da UNITECH BRASIL mantendo **nomes, formatos e
tamanhos**, ou ajuste o script e execute-o novamente.

| Arquivo | Uso | Formato |
|---|---|---|
| `res/icon.ico` | Ícone do executável/instalador (MSI copia para `Package/Resources`) | ICO 16–256 px |
| `flutter/windows/runner/resources/app_icon.ico` | Ícone embutido no `UNITECH-Remote.exe` | ICO 16–256 px |
| `flutter/assets/icon.ico` | Ícone dos atalhos (Menu Iniciar/Área de Trabalho) | ICO 16–256 px |
| `res/tray-icon.ico` | Ícone da bandeja do sistema | ICO 16–48 px |
| `flutter/assets/icon.svg`, `flutter/assets/icon.png` | Ícone dentro da interface | SVG / PNG 512 px |
| `flutter/assets/logo.png`, `flutter/assets/logo_dark.png` | Logotipo na tela principal (tema claro/escuro) | PNG 960×180 transparente |
| `res/icon.png`, `res/32x32.png`, `res/64x64.png`, `res/128x128.png`, `res/128x128@2x.png`, `res/scalable.svg` | Ícones genéricos | PNG / SVG |
| `res/msi/Package/Resources/WixUIBannerBmp.bmp` | Faixa superior do instalador | BMP 493×58 |
| `res/msi/Package/Resources/WixUIDialogBmp.bmp` | Tela inicial/final do instalador | BMP 493×312 |

Paleta provisória: azul `#0B3C78` (símbolo), azul de destaque `#0B5CAD` (botões, em
`flutter/lib/common.dart`, classe `MyTheme`), ciano `#19A7E0` (ID e detalhes).
