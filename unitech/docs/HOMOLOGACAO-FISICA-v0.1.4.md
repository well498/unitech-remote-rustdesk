# Procedimento de homologação física — UNITECH Remote Suporte v0.1.4-alpha

Somente homologação interna. Arquivos de **teste**: não distribuir a clientes.

## Preparação
- Dois computadores Windows em **redes diferentes** (ex.: escritório e 4G roteado). Para os
  testes de rede local, use os dois na mesma rede.
- Antes de cada teste, anote data/hora, versão exibida no aplicativo, tipo de instalação e
  computador de cada lado. Use somente computadores de teste autorizados, nunca equipamento
  clínico em atendimento.
- Preserve os registros originais: copie as pastas existentes para uma pasta de evidências
  identificada pelo teste e horário, sem apagar ou mover os logs ativos. Verifique os caminhos:
  - portátil e interface: `%APPDATA%\UNITECH-Remote\log`
  - serviço LocalSystem: `%WINDIR%\System32\config\systemprofile\AppData\Roaming\UNITECH-Remote\log`
  - caminho alternativo, se existir: `%WINDIR%\ServiceProfiles\LocalService\AppData\Roaming\UNITECH-Remote\log`
  - consulte os horários dos arquivos para identificar os registros efetivamente escritos.
- Em cada computador, confira o microfone em Configurações > Sistema > Som > Entrada >
  "Iniciar teste" (a barra precisa se mexer ao falar) e anote o dispositivo de entrada e de saída
  padrão.
- Ao fim de cada teste, copie os registros de ambos os computadores e anote o horário de início e fim. Guarde localmente em ZIP identificado; não publique logs brutos com IDs, senhas, dados pessoais ou informações de clientes no GitHub.

## Chat de voz (V1–V12)
Em cada teste: iniciar a chamada, aceitar, conversar **pelo menos 2 minutos**, cada lado falar e
ouvir. Anotar "ouvi / não ouvi" nos dois sentidos e qualquer aviso exibido.

| Teste | Técnico | Cliente | Conexão | Observação |
|---|---|---|---|---|
| V1 | Portátil | Portátil | Rede local (P2P) | |
| V2 | Portátil | Instalado (serviço LocalSystem) | Rede local | repete o cenário que falhou com o JV |
| V3 | Instalado | Portátil | Rede local | |
| V4 | Instalado | Instalado | Rede local | |
| V5 | Portátil | Instalado | Redes diferentes | anotar se ficou P2P ou relay (no registro: `relay` ou `punch`) |
| V6 | Portátil | Portátil "Executar como administrador" | Rede local | |
| V7 | Portátil | Portátil em conta de **usuário comum** | Rede local | |
| V8 | Portátil | Instalado, com o cliente na **tela de login/bloqueio** | Rede local | voz pode não existir sem usuário logado; anotar |
| V9 | Portátil | Instalado | Rede local | durante a chamada, trocar o microfone padrão do cliente no Windows |
| V10 | Portátil | Instalado | Rede local | em Configurações do UNITECH > Áudio, escolher o microfone manualmente |
| V11 | Portátil | Instalado | Redes diferentes | chamada de **10 minutos** |
| V12 | Portátil | Instalado | Rede local | apertar a tecla de mudo do microfone do cliente: deve aparecer "Microfone do cliente sem sinal" |

Aprovação: V1–V7, V9–V11 com áudio audível nos dois sentidos e V12 com o aviso.

## Privilégios administrativos
Siga `TESTE-PRIVILEGIOS-ADMINISTRATIVOS.md` (19 testes) em Windows 10 e 11, com conta de
administrador e conta comum.

## Android (F1–F9)
Play Protect **ativo** em todos os testes. Registrar modelo, versão do Android, origem da instalação
e capturas.

Instalação por ADB (alternativa gratuita para homologação):
1. No celular: Configurações > Sobre o telefone > tocar 7 vezes em "Número da versão"; depois
   Configurações adicionais > Opções do desenvolvedor > Depuração USB.
2. No computador: instale o "SDK Platform-Tools" do Android e conecte o cabo.
3. Execute `adb install UNITECH-Remote-Suporte-Android-arm64-TESTE.apk` e autorize no celular.

| Teste | Como | Esperado |
|---|---|---|
| F1 | Poco X6, v0.1.3 pelo gerenciador de arquivos | Bloqueio de fraude (já observado) |
| F2 | Poco X6, v0.1.4 arm64 pelo gerenciador de arquivos | **Sem** o bloqueio de fraude. Se aparecer aviso de desenvolvedor não verificado, anotar e capturar (falta o registro) |
| F3 | Poco X6, v0.1.4 arm64 por ADB | Instala |
| F4 | Depois da chave definitiva e do registro, pelo navegador | Instala sem bloqueio (critério de aprovação final) |
| F5 | Celular controla Windows e Linux (Wi-Fi e 4G/5G): tela, mouse, teclado, arquivos, chat, voz | Funciona |
| F6 | Windows vê a tela do celular: o pedido aparece e a sessão só começa depois de "Aceitar"; o usuário encerra | Funciona |
| F7 | Voz audível celular ↔ Windows nos dois sentidos | Funciona |
| F8 | Variante Controle por ADB (artefato `controle-somente-adb` do CI): a divulgação aparece antes das configurações e o técnico toca e digita depois da ativação manual | Funciona |
| F9 | Outro aparelho (ex.: Samsung) repetindo F2 e F3 | Mesmo resultado |

Se houver APK de teste anterior com assinatura incompatível, a desinstalação pode ser necessária. Antes, registre a versão e preserve configurações e evidências disponíveis; a desinstalação pode apagar dados locais e o ID. Não desinstale uma instalação funcional apenas para repetir um teste já aprovado.
