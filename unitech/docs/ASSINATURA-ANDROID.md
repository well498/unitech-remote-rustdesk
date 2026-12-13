# Assinatura do aplicativo Android — chave definitiva da UNITECH

## Por que importa
O Android só instala uma atualização se ela for assinada com **a mesma chave** da versão
instalada. Perder a chave = não conseguir mais atualizar os aplicativos (é preciso desinstalar e
instalar de novo). Vazar a chave = outra pessoa pode publicar um aplicativo que o Android aceita
como atualização do nosso.

## Chave definitiva (antes da primeira distribuição oficial)
A chave gerada durante o desenvolvimento (12/12/2026) foi transmitida por mensagem e deve ser
tratada como **chave de homologação**. Para a distribuição oficial, a UNITECH gera a chave
definitiva em um computador sob seu controle:

1. Instale o Java (JDK 17) ou o Android Studio.
2. Em um terminal, gere a chave (troque `<SENHA>` por uma senha forte, guardada no cofre de senhas):
   ```
   keytool -genkeypair -keystore unitech-remote-suporte-oficial.jks -storetype PKCS12 ^
     -alias unitech-remote-suporte -keyalg RSA -keysize 4096 -validity 10950 ^
     -dname "CN=UNITECH Remote Suporte, O=UNITECH BRASIL, C=BR"
   ```
3. Converta para texto (PowerShell): `[Convert]::ToBase64String([IO.File]::ReadAllBytes("unitech-remote-suporte-oficial.jks")) | Set-Clipboard`
4. Cadastre no GitHub (Configurações do repositório → Secrets and variables → Actions):
   `ANDROID_KEYSTORE_BASE64` (o texto copiado), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`
   (`unitech-remote-suporte`) e `ANDROID_KEY_PASSWORD`.
5. Anote a impressão digital (para conferir os APKs):
   `keytool -list -v -keystore unitech-remote-suporte-oficial.jks` → linha `SHA256`.

Nunca envie a chave ou a senha por e-mail, chat ou repositório.

6. **Registro na verificação de desenvolvedor do Android** (obrigatório no Brasil desde 30/09/2026
   para instalar fora de lojas): na conta de organização da UNITECH (Play Console ou Android
   Developer Console, ver `PLAY-PROTECT-ANDROID.md`), registre o identificador
   `br.com.unitechbrasil.remotesuporte` com o certificado desta chave. Todos os APKs (arm64, arm32,
   universal e, na Google Play, a variante `controle`) devem usar **a mesma chave**.
   Na Google Play, ative a assinatura de apps do Google Play enviando esta mesma chave como chave de
   assinatura do app, para que a versão da loja e a de download direto se atualizem entre si.

## Backup e recuperação
- Duas cópias do `.jks` + senha em locais separados (ex.: cofre de senhas da empresa e mídia
  offline guardada), com acesso restrito a responsáveis nomeados.
- Teste de recuperação anual: restaurar a cópia e conferir a impressão digital.
- Se a chave vazar: gerar nova chave e fazer a rotação pelo esquema de assinatura v3
  (`apksigner rotate` + `--lineage`, aceito a partir do Android 9), atualizar o certificado no
  registro de desenvolvedor e, para aparelhos com Android 8 ou anterior, publicar com outro
  identificador.
- No formato PKCS12, use a mesma senha para o arquivo e para a chave
  (`ANDROID_KEYSTORE_PASSWORD` = `ANDROID_KEY_PASSWORD`).

## Continuidade das atualizações
- O GitHub Actions usa somente os segredos acima; a chave existe apenas em arquivo temporário
  durante a assinatura (`unitech/ci/assinar-apk.sh`) e nunca entra no repositório.
- Sem os segredos, o build gera APKs `-TESTE` assinados com chave de depuração — **não distribuir**.
  A chave de depuração muda a cada build e a cada APK: um `-TESTE` não atualiza outro nem a versão
  oficial (é preciso desinstalar antes).
- Com a chave oficial, o `apksigner` assina nos esquemas v1, v2 e v3.
- Impressão digital da chave de homologação atual: `67:E9:D9:76:38:0E:36:BC:51:68:3B:3D:BF:0F:28:ED:1E:00:9E:88:E1:39:B3:EE:67:78:84:44:04:9C:4F:F0`.
