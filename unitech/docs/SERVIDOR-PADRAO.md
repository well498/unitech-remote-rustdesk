# Servidor UNITECH no cliente (0.1.2-alpha)

## Como funciona
- O servidor (ID/Relay) e a **chave pública** são gravados no build a partir de
  `unitech/config/servidor-padrao.env` (ou das variáveis do repositório `UNITECH_ID_SERVER`,
  `UNITECH_RS_PUB_KEY`, `UNITECH_RELAY_SERVER`). Nenhuma senha, credencial ou chave privada vai
  no executável.
- Os valores ficam **travados** (mapa nativo `OVERWRITE_SETTINGS` do RustDesk): a aba
  Configurações → Rede fica oculta (opções nativas `hide-network-settings`,
  `hide-server-settings`, `hide-proxy-settings`) e nenhuma via comum consegue redirecionar o
  cliente: arquivo de configuração do usuário, `--option`, `--config`, importação pela área de
  transferência, link de configuração ou nome do executável (`...host=...,key=....exe`).
- Servidores públicos do RustDesk (`*.rustdesk.com`) e servidores sem chave são recusados.
- A aba Segurança (senha, aceite manual, permissões) continua visível e protegida pelo botão
  nativo "Desbloquear configurações de segurança" (pede elevação de administrador no Windows).
  Geral (idioma, áudio), Exibição e Sobre continuam disponíveis.

## Trocar o servidor de um computador (somente administrador)
Em um prompt **elevado** (Executar como administrador):
```
reg add "HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote" /v IdServer /t REG_SZ /d remote.exemplo.com.br /f
reg add "HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote" /v Key /t REG_SZ /d <CHAVE_PUBLICA> /f
sc stop UNITECH-Remote & sc start UNITECH-Remote
```
Feche e abra o UNITECH Remote. Para voltar ao servidor do build:
`reg delete "HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote" /f` e reinicie o serviço.
A chave `HKLM\SOFTWARE\Policies` só pode ser alterada por administradores (controle do próprio
Windows); a política também pode ser distribuída por GPO.

## Limites conhecidos (sem ofuscação)
- O endereço do servidor não é segredo: pode ser descoberto por resolução DNS ou análise de
  tráfego. Ocultá-lo da interface só evita exposição desnecessária e alterações acidentais.
- Um administrador local do computador pode alterar a política, como pode instalar qualquer
  outro programa. A proteção é contra usuários comuns e alterações acidentais.
- A segurança real está no servidor: chave obrigatória (clientes com chave errada são recusados),
  ID + senha/aceite em cada computador e criptografia ponta a ponta do RustDesk.

## Proxy corporativo (hospitais e clínicas) — somente administrador
Na mesma chave de política, valores opcionais (usa o proxy nativo do RustDesk, SOCKS5 ou HTTP):
```
reg add "HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote" /v ProxyUrl /t REG_SZ /d socks5://proxy.hospital.local:1080 /f
reg add "HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote" /v ProxyUsername /t REG_SZ /d usuario /f
reg add "HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote" /v ProxyPassword /t REG_SZ /d senha /f
```
Reinicie o serviço `UNITECH-Remote` e reabra o aplicativo. Atenção: valores em
`HKLM\SOFTWARE\Policies` podem ser **lidos** por usuários do computador; prefira proxy sem senha
ou com conta de uso restrito. Nenhum proxy vai embutido no executável.

## Servidor em produção
`remote.unitechmedical.com.br` (registro A → 189.24.32.140, TTL 300). Clientes 0.1.1-alpha,
configurados pelo IP, continuam funcionando: mesmo servidor e mesma chave.
