# UNITECH Remote - testes automatizados de homologação no Windows (GitHub Actions windows-2022).
#
# Usa os artefatos gerados no próprio workflow:
#   -Dist      pasta com UNITECH-Remote-Suporte-Portable-x64.exe e UNITECH-Remote-Suporte-Setup-x64.msi
#   -ServerDir pasta com hbbs.exe e hbbr.exe compilados de server/ (rustdesk-server 1.1.16)
#   -Out       pasta de saída (resultados, logs, capturas)
# Cada verificação é registrada como APROVADO/REPROVADO/INCONCLUSIVO; o script termina com
# código 1 se alguma verificação obrigatória for REPROVADA.
param(
    [Parameter(Mandatory = $true)][string]$Dist,
    [Parameter(Mandatory = $true)][string]$ServerDir,
    [Parameter(Mandatory = $true)][string]$Out,
    [Parameter(Mandatory = $true)][string]$RepoRoot
)
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

$Shots = Join-Path $Out 'capturas'
$Logs = Join-Path $Out 'logs'
New-Item -ItemType Directory -Force -Path $Out, $Shots, $Logs | Out-Null
$Results = New-Object System.Collections.ArrayList
$AppName = 'UNITECH-Remote'
$InstallDir = Join-Path $env:ProgramFiles $AppName
$Exe = Join-Path $InstallDir "$AppName.exe"
$Msi = Join-Path $Dist 'UNITECH-Remote-Suporte-Setup-x64.msi'
$Portable = Join-Path $Dist 'UNITECH-Remote-Suporte-Portable-x64.exe'

function Record([string]$Id, [string]$Name, [string]$Status, [string]$Detail = '') {
    [void]$Results.Add([pscustomobject]@{ id = $Id; teste = $Name; resultado = $Status; detalhe = $Detail })
    Write-Host ("[{0}] {1} {2} {3}" -f $Status, $Id, $Name, $Detail)
}
function Check([string]$Id, [string]$Name, [bool]$Ok, [string]$Detail = '') {
    Record $Id $Name ($(if ($Ok) { 'APROVADO' } else { 'REPROVADO' })) $Detail
}

function Shot([string]$Name) {
    Start-Sleep -Milliseconds 800
    $b = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Left, $b.Top, 0, 0, $bmp.Size)
    $bmp.Save((Join-Path $Shots "$Name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    # Cópia reduzida em base64 no log, para conferência sem baixar artefatos.
    $w = [int]($b.Width * 0.6); $h = [int]($b.Height * 0.6)
    $small = New-Object System.Drawing.Bitmap $w, $h
    $g2 = [System.Drawing.Graphics]::FromImage($small)
    $g2.InterpolationMode = 'HighQualityBicubic'
    $g2.DrawImage($bmp, 0, 0, $w, $h)
    $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
    $ep = New-Object System.Drawing.Imaging.EncoderParameters 1
    $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), 70L
    $ms = New-Object System.IO.MemoryStream
    $small.Save($ms, $codec, $ep)
    Write-Host ("##CAPTURA {0} {1}" -f $Name, [Convert]::ToBase64String($ms.ToArray()))
    $g.Dispose(); $bmp.Dispose(); $g2.Dispose(); $small.Dispose(); $ms.Dispose()
}

function Invoke-AppCli([string[]]$CliArgs) {
    # Executável GUI: a saída só aparece com o stdout redirecionado para arquivo.
    $f = [System.IO.Path]::GetTempFileName()
    Start-Process -FilePath $Exe -ArgumentList $CliArgs -RedirectStandardOutput $f -Wait -WindowStyle Hidden | Out-Null
    $o = Get-Content $f -Raw -ErrorAction SilentlyContinue
    Remove-Item $f -ErrorAction SilentlyContinue
    if ($null -eq $o) { return '' }
    return $o.Trim()
}

function UiProcesses {
    Get-CimInstance Win32_Process | Where-Object {
        ($_.Name -in @("$AppName.exe", 'rustdesk.exe')) -and
        ($_.CommandLine -notmatch '--service|--server|--tray')
    }
}
function CloseUi {
    UiProcesses | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Seconds 2
}

# --- Auditoria de rede: log de DNS por processo + amostragem de conexões TCP ---------------------
wevtutil sl Microsoft-Windows-DNS-Client/Operational /e:true | Out-Null
wevtutil cl Microsoft-Windows-DNS-Client/Operational | Out-Null
$Sampler = Start-Job -ArgumentList $Logs, $AppName -ScriptBlock {
    param($Logs, $AppName)
    $pidFile = Join-Path $Logs 'pids.csv'; $tcpFile = Join-Path $Logs 'tcp.csv'
    while ($true) {
        $ps = Get-Process -Name $AppName, 'rustdesk', 'RuntimeBroker_rustdesk' -ErrorAction SilentlyContinue
        foreach ($p in $ps) { "{0},{1}" -f $p.Id, $p.ProcessName | Add-Content $pidFile }
        $ids = @($ps | ForEach-Object { $_.Id })
        if ($ids.Count -gt 0) {
            Get-NetTCPConnection -ErrorAction SilentlyContinue | Where-Object { $ids -contains $_.OwningProcess } |
                ForEach-Object { "{0},{1},{2},{3}" -f $_.OwningProcess, $_.RemoteAddress, $_.RemotePort, $_.State } |
                Add-Content $tcpFile
        }
        Start-Sleep -Seconds 2
    }
}

# --- Servidor de homologação local (HBBS + HBBR, chave obrigatória) -------------------------------
$SrvWork = Join-Path $Out 'servidor'
New-Item -ItemType Directory -Force -Path $SrvWork | Out-Null
# Ordem obrigatória: o HBBS cria a chave; só então o HBBR inicia e lê a mesma chave.
$hbbs = Start-Process -FilePath (Join-Path $ServerDir 'hbbs.exe') -ArgumentList '-r', '127.0.0.1:21117', '-k', '_' -WorkingDirectory $SrvWork `
    -RedirectStandardOutput (Join-Path $Logs 'hbbs.log') -RedirectStandardError (Join-Path $Logs 'hbbs.err.log') -PassThru -WindowStyle Hidden
$pub = Join-Path $SrvWork 'id_ed25519.pub'
for ($i = 0; $i -lt 30 -and -not (Test-Path $pub); $i++) { Start-Sleep -Seconds 1 }
Start-Sleep -Seconds 1
$hbbr = Start-Process -FilePath (Join-Path $ServerDir 'hbbr.exe') -ArgumentList '-k', '_' -WorkingDirectory $SrvWork `
    -RedirectStandardOutput (Join-Path $Logs 'hbbr.log') -RedirectStandardError (Join-Path $Logs 'hbbr.err.log') -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 2
$Key = (Get-Content $pub -Raw).Trim()
Check 'S1' 'Servidor HBBS/HBBR iniciado e chave gerada' ([bool]$Key) "chave=$Key"
$LanIp = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } | Select-Object -First 1).IPAddress
python (Join-Path $RepoRoot 'unitech/tests/server_smoke_test.py') $LanIp $Key *> (Join-Path $Logs 'server_smoke_test.log')
Check 'S2' 'Teste de protocolo do servidor (8 verificações, inclui chave incorreta e relay)' ($LASTEXITCODE -eq 0) (Get-Content (Join-Path $Logs 'server_smoke_test.log') -Tail 1)

# --- 1. Versão portátil ----------------------------------------------------------------------------
$cfgDir = Join-Path $env:APPDATA "$AppName\config"
New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null
@"
rendezvous_server = ''
nat_type = 0
serial = 0

[options]
custom-rendezvous-server = '127.0.0.1'
key = '$Key'
"@ | Set-Content -Encoding UTF8 (Join-Path $cfgDir "${AppName}2.toml")
$p = Start-Process -FilePath $Portable -PassThru
Start-Sleep -Seconds 35
$alive = @(UiProcesses).Count -gt 0
Shot '01-portatil-tela-principal'
Check 'T01' 'Inicialização da versão portátil' $alive ("processos: " + ((UiProcesses | ForEach-Object { $_.Name }) -join ','))
CloseUi
Get-Process -Name $AppName, 'rustdesk', 'UNITECH-Remote-Suporte-Portable-x64' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

# --- 2. Instalação MSI e serviço -------------------------------------------------------------------
$inst = Start-Process msiexec.exe -ArgumentList '/i', "`"$Msi`"", '/qn', '/norestart', '/l*v', "`"$(Join-Path $Logs 'msi-install.log')`"" -Wait -PassThru
Check 'T02' 'Instalação pelo MSI' ($inst.ExitCode -eq 0 -and (Test-Path $Exe)) "exit=$($inst.ExitCode) exe=$(Test-Path $Exe)"
$svc = $null
for ($i = 0; $i -lt 60; $i++) { $svc = Get-Service -Name $AppName -ErrorAction SilentlyContinue; if ($svc -and $svc.Status -eq 'Running') { break }; Start-Sleep -Seconds 1 }
$cim = Get-CimInstance Win32_Service -Filter "Name='$AppName'"
Check 'T15' 'Serviço Windows instalado, em execução e com início automático' ($svc -and $svc.Status -eq 'Running' -and $cim.StartMode -eq 'Auto') "nome=$($cim.Name) exibicao='$($cim.DisplayName)' status=$($svc.Status) inicio=$($cim.StartMode) conta=$($cim.StartName)"
$meta = (Get-Item $Exe).VersionInfo
Check 'T02b' 'Metadados do executável instalado' ($meta.ProductName -eq 'UNITECH Remote Suporte' -and $meta.CompanyName -eq 'UNITECH BRASIL') "produto='$($meta.ProductName)' empresa='$($meta.CompanyName)' descricao='$($meta.FileDescription)' versao=$($meta.ProductVersion)"

# --- 3. Configuração do servidor, ID e senha permanente ---------------------------------------------
# Servidor UNITECH embutido: o app instalado já vem apontando para a VPS, sem configuração manual.
$defCfg = Join-Path $RepoRoot 'unitech/config/servidor-padrao.env'
$expSrv = ''; $expKey = ''
if (Test-Path $defCfg) {
    foreach ($l in Get-Content $defCfg) { if ($l -match '^UNITECH_ID_SERVER=(.+)$') { $expSrv = $Matches[1].Trim() }; if ($l -match '^UNITECH_RS_PUB_KEY=(.+)$') { $expKey = $Matches[1].Trim() } }
}
$s0 = Invoke-AppCli @('--option', 'custom-rendezvous-server')
$k0 = Invoke-AppCli @('--option', 'key')
Check 'C0' 'Servidor e chave pública UNITECH configurados automaticamente (sem configuração manual)' ($expSrv -and $s0 -match [regex]::Escape($expSrv) -and $k0 -match [regex]::Escape($expKey)) "servidor='$s0' chave='$k0' esperado='$expSrv'"
# Política de administrador (HKLM, somente administradores gravam): único meio de trocar o servidor.
function Set-UnitechPolicy([string]$Server, [string]$PolicyKey) {
    $pk = 'HKLM:\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote'
    New-Item -Path $pk -Force | Out-Null
    Set-ItemProperty -Path $pk -Name IdServer -Value $Server
    Set-ItemProperty -Path $pk -Name Key -Value $PolicyKey
}
# Tentativa de redirecionar pelo caminho comum (linha de comando/configuração): deve ser ignorada.
Invoke-AppCli @('--option', 'custom-rendezvous-server', 'servidor-nao-autorizado.example.net') | Out-Null
$sRedir = Invoke-AppCli @('--option', 'custom-rendezvous-server')
Check 'C2' 'Servidor não pode ser alterado sem a política de administrador' ($expSrv -and $sRedir -match [regex]::Escape($expSrv) -and $sRedir -notmatch 'example') "servidor após tentativa: '$sRedir'"
Set-UnitechPolicy '127.0.0.1' $Key
$Pw = 'Hm' + [Guid]::NewGuid().ToString('N').Substring(0, 12) + '#9'
$o3 = Invoke-AppCli @('--password', $Pw)
Restart-Service -Name $AppName -Force
Start-Sleep -Seconds 10
$o0 = Invoke-AppCli @('--option', 'custom-rendezvous-server')
Record 'C1' 'Servidor de homologação pela política de administrador + senha permanente por linha de comando' ($(if ($o3 -match 'Done') { 'APROVADO' } else { 'REPROVADO' })) "senha: '$o3' servidor lido: '$o0'"
Start-Sleep -Seconds 20
$Id = Invoke-AppCli @('--get-id')
Check 'T03' 'Geração automática do ID' ($Id -match '^\d{8,12}$') "id=$Id"
python (Join-Path $RepoRoot 'unitech/tests/check_online.py') $LanIp $Id *> (Join-Path $Logs 'check_online.log')
Check 'T03b' 'ID registrado e online no servidor UNITECH (HBBS)' ($LASTEXITCODE -eq 0) (Get-Content (Join-Path $Logs 'check_online.log') -Tail 1)

# --- Telas ------------------------------------------------------------------------------------------
Start-Process -FilePath $Exe
Start-Sleep -Seconds 25
Shot '02-instalado-tela-principal'
CloseUi

# --- 5/6/10/16. Conexão por ID e senha (P2P via servidor UNITECH) -----------------------------------
$hbbrBefore = (Get-Content (Join-Path $Logs 'hbbr.log') -ErrorAction SilentlyContinue | Measure-Object -Line).Lines
Start-Process -FilePath $Exe -ArgumentList '--connect', $Id, '--password', $Pw
Start-Sleep -Seconds 30
Shot '03-sessao-remota-conexao-direta'
$cm = Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "$AppName.exe" -and $_.CommandLine -match '--cm' }
Record 'T05' 'Conexão por ID e senha' ($(if ($cm) { 'APROVADO' } else { 'INCONCLUSIVO' })) "janela de gerenciamento de conexão (--cm) no lado controlado: $([bool]$cm); conferir captura 03"
Shot '04-janela-conexao-controlado'
CloseUi
Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "$AppName.exe" -and $_.CommandLine -match '--cm' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 5

# --- 17. Conexão forçada via Relay ------------------------------------------------------------------
Start-Sleep -Seconds 15
$relayWatch = Start-Job -ScriptBlock {
    $seen = @{}
    for ($i = 0; $i -lt 120; $i++) {
        Get-NetTCPConnection -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -eq 21117 -or $_.RemotePort -eq 21117 } |
            Where-Object { $_.State -ne 'Listen' } |
            ForEach-Object { $seen["$($_.LocalAddress):$($_.LocalPort)->$($_.RemoteAddress):$($_.RemotePort) $($_.State) pid=$($_.OwningProcess)"] = 1 }
        Start-Sleep -Milliseconds 300
    }
    $seen.Keys
}
Start-Process -FilePath $Exe -ArgumentList '--connect', $Id, '--password', $Pw, '--relay'
Start-Sleep -Seconds 30
Shot '05-sessao-remota-via-relay'
$relayConns = @(Receive-Job $relayWatch -Wait)
Write-Host "Conexoes na porta 21117 durante o teste de relay: $($relayConns.Count)"
$relayConns | ForEach-Object { Write-Host "  $_" }
$hbbrLog = @(Get-Content (Join-Path $Logs 'hbbr.log') -ErrorAction SilentlyContinue | Select-Object -Skip $hbbrBefore) + @(Get-Content (Join-Path $Logs 'hbbr.err.log') -ErrorAction SilentlyContinue)
$relayed = (@($hbbrLog | Select-String -Pattern 'got paired').Count -gt 0) -or (@($relayConns | Where-Object { $_ -match 'Established' }).Count -ge 2)
Record 'T17' 'Conexão utilizando Relay (HBBR)' ($(if ($relayed) { 'APROVADO' } else { 'INCONCLUSIVO' })) ("conexoes 21117: $($relayConns.Count). Em maquina unica o cliente faz antes a conexao direta local (is_local) e a sessao via relay forcado cai; exige teste entre dois computadores em redes diferentes")
CloseUi
Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "$AppName.exe" -and $_.CommandLine -match '--cm' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 5

# --- 11. Transferência de arquivos ------------------------------------------------------------------
Start-Process -FilePath $Exe -ArgumentList '--file-transfer', $Id, '--password', $Pw
Start-Sleep -Seconds 30
Shot '06-transferencia-de-arquivos'
CloseUi
Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "$AppName.exe" -and $_.CommandLine -match '--cm' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 5

# --- 6. Janela de autorização (aceite manual) -------------------------------------------------------
$o4 = Invoke-AppCli @('--option', 'approve-mode', 'click')
Start-Process -FilePath $Exe -ArgumentList '--connect', $Id
Start-Sleep -Seconds 30
Shot '07-janela-de-autorizacao'
Record 'T06' 'Janela de autorização exibida (aceite manual)' 'INCONCLUSIVO' 'conferir captura 07; o clique em Aceitar/Recusar exige teste manual'
CloseUi
Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "$AppName.exe" -and $_.CommandLine -match '--cm' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
$o5 = Invoke-AppCli @('--option', 'approve-mode', 'password')
Start-Sleep -Seconds 5

# --- 18. Chave de servidor incorreta ----------------------------------------------------------------
Set-UnitechPolicy '127.0.0.1' 'Q2hhdmVJbmNvcnJldGFQYXJhVGVzdGVVTklURUNIMDE='
Restart-Service -Name $AppName -Force
Start-Sleep -Seconds 15
Start-Process -FilePath $Exe -ArgumentList '--connect', $Id, '--password', $Pw
Start-Sleep -Seconds 25
Shot '08-chave-de-servidor-incorreta'
$hbbsWarn = @(Get-Content (Join-Path $Logs 'hbbs.log') -ErrorAction SilentlyContinue | Select-String 'invalid key|LICENSE_MISMATCH|Authentication failed')
Check 'T18' 'Recusa de chave de servidor incorreta' ($hbbsWarn.Count -gt 0) ("hbbs: " + (($hbbsWarn | Select-Object -Last 1) -join ''))
CloseUi
Set-UnitechPolicy '127.0.0.1' $Key

# --- 4. Persistência do ID após reinício do serviço -------------------------------------------------
Restart-Service -Name $AppName -Force
Start-Sleep -Seconds 20
$Id2 = Invoke-AppCli @('--get-id')
Check 'T04' 'Persistência do ID após reinício do serviço' (($Id -match '^\d{8,12}$') -and ($Id2 -eq $Id)) "antes=$Id depois=$Id2"

# --- Privilégios administrativos: serviço, recuperação e processo de captura ----------------------
$cimS = Get-CimInstance Win32_Service -Filter "Name='$AppName'"
Check 'P1' 'Serviço com início automático executado como LocalSystem' ($cimS.StartMode -eq 'Auto' -and $cimS.StartName -eq 'LocalSystem') "inicio=$($cimS.StartMode) conta=$($cimS.StartName)"
$qf = (& sc.exe qfailure $AppName) -join ' '
Check 'P2' 'Recuperação automática configurada no serviço (reiniciar após falha)' ($qf -match 'RESTART') ($qf -replace '\s+', ' ')
$srv = Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "$AppName.exe" -and $_.CommandLine -match '--server' } | Select-Object -First 1
$own = if ($srv) { (Invoke-CimMethod -InputObject $srv -MethodName GetOwner) } else { $null }
Check 'P3' 'Processo de captura (--server) na sessão do usuário com privilégios de SYSTEM (UAC, tela segura e login)' ($srv -and $own.User -eq 'SYSTEM' -and $srv.SessionId -gt 0) "sessao=$($srv.SessionId) dono=$($own.Domain)\$($own.User)"
$pid1 = $cimS.ProcessId
Stop-Process -Id $pid1 -Force -ErrorAction SilentlyContinue
$back = $null
for ($i = 0; $i -lt 40; $i++) { Start-Sleep 2; $c = Get-CimInstance Win32_Service -Filter "Name='$AppName'"; if ($c.State -eq 'Running' -and $c.ProcessId -ne $pid1 -and $c.ProcessId -gt 0) { $back = $c; break } }
Start-Sleep 15
$IdAfter = Invoke-AppCli @('--get-id')
Check 'P4' 'Serviço se recupera sozinho após falha (processo encerrado à força) e mantém o ID' ($back -and $IdAfter -eq $Id) "pid antes=$pid1 depois=$($back.ProcessId) id=$IdAfter"

# --- Sobre (créditos e licença) ---------------------------------------------------------------------
Start-Process -FilePath $Exe
Start-Sleep -Seconds 20
Shot '09-tela-principal-final'
CloseUi

# --- 19. Desinstalação ------------------------------------------------------------------------------
$un = Start-Process msiexec.exe -ArgumentList '/x', "`"$Msi`"", '/qn', '/norestart', '/l*v', "`"$(Join-Path $Logs 'msi-uninstall.log')`"" -Wait -PassThru
Start-Sleep -Seconds 5
$svcAfter = Get-Service -Name $AppName -ErrorAction SilentlyContinue
Check 'T19' 'Desinstalação (serviço e programa removidos)' ($un.ExitCode -eq 0 -and -not $svcAfter -and -not (Test-Path $Exe)) "exit=$($un.ExitCode) servico_existe=$([bool]$svcAfter) exe_existe=$(Test-Path $Exe)"

# --- Auditoria de rede ------------------------------------------------------------------------------
Stop-Job $Sampler | Out-Null
$pidMap = @{}
if (Test-Path (Join-Path $Logs 'pids.csv')) {
    Get-Content (Join-Path $Logs 'pids.csv') | ForEach-Object { $a = $_.Split(','); $pidMap[[int]$a[0]] = $a[1] }
}
$dns = Get-WinEvent -LogName Microsoft-Windows-DNS-Client/Operational -ErrorAction SilentlyContinue |
    Where-Object { $_.Id -eq 3006 -and $pidMap.ContainsKey([int]$_.ProcessId) } |
    ForEach-Object { [pscustomobject]@{ processo = $pidMap[[int]$_.ProcessId]; nome = $_.Properties[0].Value } } |
    Sort-Object processo, nome -Unique
$dns | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $Out 'auditoria-dns.csv')
$tcp = @()
if (Test-Path (Join-Path $Logs 'tcp.csv')) {
    $tcp = Get-Content (Join-Path $Logs 'tcp.csv') | ForEach-Object { $a = $_.Split(','); $a[1] + ':' + $a[2] } | Sort-Object -Unique
}
$tcp | Set-Content (Join-Path $Out 'auditoria-tcp.txt')
# O servidor UNITECH padrão (unitech/config/servidor-padrao.env) é nosso, não é terceiro.
$ownServer = ''
$cfgFile = Join-Path $RepoRoot 'unitech/config/servidor-padrao.env'
if (Test-Path $cfgFile) { $l = Select-String -Path $cfgFile -Pattern '^UNITECH_ID_SERVER=(.+)$' | Select-Object -First 1; if ($l) { $ownServer = $l.Matches[0].Groups[1].Value.Trim() } }
$ownAddrs = @()
if ($ownServer) { $ownAddrs = @($ownServer) + @(try { [System.Net.Dns]::GetHostAddresses($ownServer) | ForEach-Object { $_.IPAddressToString } } catch { @() }) }
$allowed = '^(127\.|0\.0\.0\.0|::1|::|' + [regex]::Escape($LanIp) + (($ownAddrs | ForEach-Object { '|' + [regex]::Escape($_) + ':' }) -join '') + ')'
$external = @($tcp | Where-Object { $_ -notmatch $allowed })
$dnsNames = @($dns | ForEach-Object { $_.nome } | Sort-Object -Unique)
Check 'R1' 'Aplicativo sem conexões TCP fora do servidor de homologação e do servidor UNITECH' ($external.Count -eq 0) ("destinos: " + ($tcp -join ' '))
Record 'R2' 'Consultas DNS feitas pelo aplicativo' 'INFORMATIVO' ("nomes: " + $(if ($dnsNames.Count) { $dnsNames -join ' ' } else { '(nenhum)' }))

Stop-Process -Id $hbbs.Id, $hbbr.Id -Force -ErrorAction SilentlyContinue

# --- Logs do cliente (diagnóstico) -----------------------------------------------------------------
$clientLogs = Join-Path $Logs 'cliente'
New-Item -ItemType Directory -Force -Path $clientLogs | Out-Null
foreach ($root in @("$env:APPDATA\$AppName\log", "$env:windir\ServiceProfiles\LocalService\AppData\Roaming\$AppName\log", "$env:windir\System32\config\systemprofile\AppData\Roaming\$AppName\log")) {
    if (Test-Path $root) {
        $dest = Join-Path $clientLogs (($root -replace '[:\\]', '_'))
        Copy-Item -Recurse -Force $root $dest -ErrorAction SilentlyContinue
    }
}
Write-Host '--- Linhas de log do cliente sobre relay ---'
Get-ChildItem $clientLogs -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
    Select-String -Path $_.FullName -Pattern 'relay|Relay|force_relay|21117|Reset|reset' -ErrorAction SilentlyContinue |
        Select-Object -Last 25 | ForEach-Object { Write-Host ("{0}: {1}" -f $_.Filename, $_.Line) }
}
Write-Host '--- hbbs.log (final) ---'
Get-Content (Join-Path $Logs 'hbbs.log') -Tail 40 -ErrorAction SilentlyContinue | ForEach-Object { Write-Host $_ }

# --- Relatório --------------------------------------------------------------------------------------
# Suíte de regressão obrigatória (unitech/docs/REGRESSAO-OBRIGATORIA.md): um teste removido ou que
# deixou de rodar reprova a execução, para nenhuma funcionalidade aprovada perder a cobertura.
$required = @('S1', 'S2', 'T01', 'T02', 'T02b', 'T15', 'C0', 'C1', 'C2', 'T03', 'T03b', 'T04', 'T05', 'T18', 'P1', 'P2', 'P3', 'P4', 'T19', 'R1')
$missing = @($required | Where-Object { $id = $_; -not ($Results | Where-Object { $_.id -eq $id }) })
foreach ($m in $missing) { Record $m 'Teste obrigatório não executado' 'REPROVADO' '' }
$Results | ConvertTo-Json -Depth 3 | Set-Content -Encoding UTF8 (Join-Path $Out 'resultados.json')
$md = @('| ID | Teste | Resultado | Detalhe |', '|---|---|---|---|')
$md += $Results | ForEach-Object { "| $($_.id) | $($_.teste) | $($_.resultado) | $(($_.detalhe -replace '\|', '/')) |" }
$md | Set-Content -Encoding UTF8 (Join-Path $Out 'resultados.md')
if ($env:GITHUB_STEP_SUMMARY) { $md | Add-Content $env:GITHUB_STEP_SUMMARY }
$failed = @($Results | Where-Object { $_.resultado -eq 'REPROVADO' -or ($_.id -in $required -and $_.resultado -ne 'APROVADO') })
Write-Host "Reprovados ou obrigatórios sem aprovação: $($failed.Count)"
if ($failed.Count -gt 0) { exit 1 } else { exit 0 }
