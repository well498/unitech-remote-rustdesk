# Diretriz estratégica permanente — compatibilidade do UNITECH Remote Suporte

Determinada por Wellington (UNITECH BRASIL) em 15/12/2026. Vale para todas as versões futuras e
só pode ser alterada por decisão registrada do proprietário.

## Objetivo
Solução profissional de acesso remoto, comparável ao AnyDesk em facilidade de uso, desempenho,
estabilidade e amplitude de compatibilidade, com tecnologia, identidade e infraestrutura próprias
da UNITECH. Atende equipamentos de diagnóstico por imagem que ainda usam Windows antigo.

## Requisitos fundamentais
1. Um único arquivo de distribuição: `UNITECH-Remote-Suporte.exe`.
2. Identificação automática do sistema operacional, Service Pack e arquitetura nativa.
3. Seleção automática do motor compatível e homologado.
4. Execução portátil; instalação opcional como serviço do Windows.
5. Acesso por ID e senha ou por autorização do usuário.
6. Comunicação entre versões e arquiteturas diferentes (protocolo único e interoperável).
7. Controle remoto, transferência de arquivos e voz, conforme a viabilidade de cada plataforma.
8. Uso exclusivo da infraestrutura própria da UNITECH.
9. Baixo consumo de memória, processamento e banda.
10. Identidade visual e mecanismos de segurança preservados.
11. O projeto não se limita ao RustDesk atual: motores independentes são admitidos, desde que
    falem o mesmo protocolo.
12. A segurança dos sistemas modernos não é reduzida para atender os antigos. Windows XP não fica
    exposto diretamente à internet: só conexões de saída para o servidor UNITECH, com a mesma
    criptografia ponta a ponta, e isolamento de rede recomendado no cliente.
13. Uma plataforma só é "suportada" depois de homologação real naquele sistema e arquitetura.
    Compilar ou passar no CI não basta.
14. Releases públicas congeladas até a homologação. O desenvolvimento continua.

## Matriz de compatibilidade (objetivo) e situação em 15/12/2026

| Sistema | Arquitetura | Motor previsto | Situação |
|---|---|---|---|
| Windows XP SP3 | x86 | XP (legado + YY-Thunks, captura GDI) | Candidato compilado, sem imports ausentes, aprovado no CI em hospedeiro moderno; falta teste real |
| Windows XP x64 SP2 | x64 | XP (32 bits sobre 64) | Candidato compilado, sem imports ausentes, aprovado no CI em hospedeiro moderno; falta teste real |
| Windows Vista SP2 | x86 / x64 | XP | Candidato compilado, sem imports ausentes, aprovado no CI em hospedeiro moderno; falta teste real |
| Windows 7 SP1 | x86 / x64 | Legado x86 (Sciter) | Motor aprovado no CI (32 bits sobre Windows Server 2022); falta teste real |
| Windows 8 / 8.1 | x86 / x64 | Legado x86 | Idem |
| Windows 10 | x86 | Legado x86 | Idem |
| Windows 10 | x64 | Moderno x64 (Flutter) | Homologado fisicamente na linha 0.1.x (funções básicas) |
| Windows 10 | ARM64 | Legado x86 por emulação; ARM64 nativo previsto | Falta teste real |
| Windows 11 | x64 | Moderno x64 | Homologado fisicamente na linha 0.1.x (funções básicas) |
| Windows 11 | ARM64 | Moderno x64 por emulação; ARM64 nativo previsto | Falta teste real (há executores ARM64 no CI) |

"Homologado" aqui segue `HOMOLOGACAO-FISICA-RESULTADOS.md`; privilégios administrativos,
pré-login e relay ainda têm pendências próprias.

## Arquitetura
- **Lançador único** (`libs/portable`, 32 bits, compilado para rodar do XP ao 11): detecta versão,
  build e arquitetura nativa (inclusive ARM64 sob emulação), escolhe o motor embutido, extrai em
  pasta própria por motor e executa. Sem motor homologado para o sistema, mostra mensagem clara.
  `UNITECH_REMOTE_ENGINE` permite ao técnico escolher outro motor embutido compatível.
- **Motores** (todos com o mesmo protocolo, servidor fixo, política de administrador e marca):
  - `x64` moderno (Flutter) — Windows 10/11 x64.
  - `arm64` nativo — previsto, a partir do suporte ARM64 do projeto base (Flutter 3.44).
  - `x86` legado (Sciter) — Windows 7 SP1 a 10, 32 e 64 bits.
  - `xp` — mesmo código do legado, sem codecs de hardware, com YY-Thunks + VC-LTL5 (APIs que o XP
    não tem), captura por GDI e DLLs modernas carregadas sob demanda.
- **Plano B para o XP:** se o motor `xp` não se mostrar estável em máquina real, desenvolver um
  motor nativo em C, somente lado atendido (registro, sessão, vídeo, teclado/mouse, arquivos),
  falando o mesmo protocolo e testado no CI contra o técnico moderno.
- **Interoperabilidade:** todo motor novo precisa passar no teste "técnico moderno x64 controla
  este motor" com sessão autenticada, além do teste de senha incorreta.

## Ordem de trabalho
1. Windows 7 SP1 x86 e x64 (cliente real aguardando) — teste físico do lançador.
2. Windows XP SP3 x86 / XP x64 — candidato `xp` nas VMs do laboratório.
3. Windows 8.1, 10 x86, Vista.
4. ARM64: teste do lançador em Windows 11 ARM64 e motor ARM64 nativo.
5. v1.0.0 somente com a matriz homologada (ou com as exceções registradas pelo proprietário).
