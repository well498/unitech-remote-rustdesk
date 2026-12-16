# UNITECH Remote Suporte - Legacy x86 (Sciter) functional tests on GitHub Actions (windows-2022, WOW64).
# ASCII only: Windows PowerShell 5 reads this file as ANSI.
#
# This runs the 32-bit candidate on a 64-bit Windows Server. It proves the x86 engine works
# (start, identity, own server, install, service, connection, interop with the modern x64 client).
# It does NOT prove Windows 7 compatibility: that needs a real Windows 7 SP1 x86 machine.
#
#   -LegacyDir folder with UNITECH-Remote.exe + sciter.dll (lab package)
#   -ModernDist folder with UNITECH-Remote-Suporte-Portable-x64.exe (optional: interop test)
#   -ServerDir  folder with hbbs.exe / hbbr.exe
param(
    [Parameter(Mandatory = $true)][string]$LegacyDir,
    [string]$ModernDist = '',
    [Parameter(Mandatory = $true)][string]$ServerDir,
    [Parameter(Mandatory = $true)][string]$Out,
    [Parameter(Mandatory = $true)][string]$RepoRoot
)
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$Shots = Join-Path $Out 'capturas'; $Logs = Join-Path $Out 'logs'
New-Item -ItemType Directory -Force -Path $Out, $Shots, $Logs | Out-Null
$Results = New-Object System.Collections.ArrayList
$AppName = 'UNITECH-Remote'
$LabExe = Join-Path $LegacyDir "$AppName.exe"

function Record([string]$Id, [string]$Name, [string]$Status, [string]$Detail = '') {
    [void]$Results.Add([pscustomobject]@{ id = $Id; teste = $Name; resultado = $Status; detalhe = $Detail })
    Write-Host ("[{0}] {1} {2} {3}" -f $Status, $Id, $Name, $Detail)
}
function Check([string]$Id, [string]$Name, [bool]$Ok, [string]$Detail = '') { Record $Id $Name ($(if ($Ok) { 'APROVADO' } else { 'REPROVADO' })) $Detail }
function Shot([string]$Name) {
    Start-Sleep -Milliseconds 800
    $b = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Left, $b.Top, 0, 0, $bmp.Size)
    $bmp.Save((Join-Path $Shots "$Name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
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
function Invoke-Cli([string]$Exe, [string[]]$CliArgs, [int]$TimeoutSec = 90) {
    $f = [System.IO.Path]::GetTempFileName()
    $p = Start-Process -FilePath $Exe -ArgumentList $CliArgs -RedirectStandardOutput $f -PassThru -WindowStyle Hidden
    if (-not $p.WaitForExit($TimeoutSec * 1000)) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue; Write-Host "CLI timeout: $CliArgs" }
    $o = Get-Content $f -Raw -ErrorAction SilentlyContinue
    Remove-Item $f -ErrorAction SilentlyContinue
    if ($null -eq $o) { return '' }
    return $o.Trim()
}
function AppProcs { Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "$AppName.exe" } }
function UiProcs { AppProcs | Where-Object { $_.CommandLine -notmatch '--service|--server|--tray|--cm' } }
function CmProcs { AppProcs | Where-Object { $_.CommandLine -match '--cm' } }
function CloseUi {
    UiProcs | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Get-Process -Name 'UNITECH-Remote-Suporte-Portable-x64' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
}
function CloseCm { CmProcs | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; Start-Sleep -Seconds 3 }
# A session is only counted as established when the controlling side logs the peer information,
# which the engine sends after the password was accepted (a connection window alone is not proof).
function PeerInfoCount {
    @(Get-ChildItem "$env:APPDATA\$AppName\log" -Recurse -File -ErrorAction SilentlyContinue |
        ForEach-Object { Select-String -Path $_.FullName -Pattern 'handle_peer_info' -ErrorAction SilentlyContinue }).Count
}
function Set-Policy([string]$Server, [string]$PolicyKey) {
    # 32-bit processes on 64-bit Windows read the WOW6432Node view; write both views.
    foreach ($view in '/reg:32', '/reg:64') {
        & reg.exe add 'HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote' /v IdServer /t REG_SZ /d $Server /f $view | Out-Null
        & reg.exe add 'HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote' /v Key /t REG_SZ /d $PolicyKey /f $view | Out-Null
    }
}
function PeInfo([string]$Path) {
    $b = [System.IO.File]::ReadAllBytes($Path)
    $pe = [BitConverter]::ToInt32($b, 0x3c)
    $machine = [BitConverter]::ToUInt16($b, $pe + 4)
    $osMajor = [BitConverter]::ToUInt16($b, $pe + 24 + 40); $osMinor = [BitConverter]::ToUInt16($b, $pe + 24 + 42)
    $ssMajor = [BitConverter]::ToUInt16($b, $pe + 24 + 48); $ssMinor = [BitConverter]::ToUInt16($b, $pe + 24 + 50)
    [pscustomobject]@{ machine = ('0x{0:x}' -f $machine); os = "$osMajor.$osMinor"; subsystem = "$ssMajor.$ssMinor" }
}

# --- Network audit sampler ------------------------------------------------------------------------
$Sampler = Start-Job -ArgumentList $Logs, $AppName -ScriptBlock {
    param($Logs, $AppName)
    $tcpFile = Join-Path $Logs 'tcp.csv'
    while ($true) {
        $ids = @(Get-Process -Name $AppName -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
        if ($ids.Count -gt 0) {
            Get-NetTCPConnection -ErrorAction SilentlyContinue | Where-Object { $ids -contains $_.OwningProcess } |
                ForEach-Object { "{0}:{1}" -f $_.RemoteAddress, $_.RemotePort } | Add-Content $tcpFile
        }
        Start-Sleep -Seconds 2
    }
}

# --- L0: binary ----------------------------------------------------------------------------------
$pe = PeInfo $LabExe
$meta = (Get-Item $LabExe).VersionInfo
Check 'L0' 'Executavel x86 (PE32) com metadados UNITECH' ($pe.machine -eq '0x14c' -and $meta.ProductName -eq 'UNITECH Remote Suporte' -and $meta.CompanyName -eq 'UNITECH BRASIL') "machine=$($pe.machine) os_minimo=$($pe.os) subsistema=$($pe.subsystem) produto='$($meta.ProductName)' empresa='$($meta.CompanyName)' host=$([Environment]::OSVersion.VersionString)"

# --- Local homologation server -------------------------------------------------------------------
$SrvWork = Join-Path $Out 'servidor'
New-Item -ItemType Directory -Force -Path $SrvWork | Out-Null
$hbbs = Start-Process -FilePath (Join-Path $ServerDir 'hbbs.exe') -ArgumentList '-r', '127.0.0.1:21117', '-k', '_' -WorkingDirectory $SrvWork `
    -RedirectStandardOutput (Join-Path $Logs 'hbbs.log') -RedirectStandardError (Join-Path $Logs 'hbbs.err.log') -PassThru -WindowStyle Hidden
$pub = Join-Path $SrvWork 'id_ed25519.pub'
for ($i = 0; $i -lt 30 -and -not (Test-Path $pub); $i++) { Start-Sleep -Seconds 1 }
Start-Sleep -Seconds 1
$hbbr = Start-Process -FilePath (Join-Path $ServerDir 'hbbr.exe') -ArgumentList '-k', '_' -WorkingDirectory $SrvWork `
    -RedirectStandardOutput (Join-Path $Logs 'hbbr.log') -RedirectStandardError (Join-Path $Logs 'hbbr.err.log') -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 2
$Key = (Get-Content $pub -Raw).Trim()
Check 'S1' 'Servidor de homologacao iniciado e chave gerada' ([bool]$Key) ''
$LanIp = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } | Select-Object -First 1).IPAddress
Set-Policy '127.0.0.1' $Key

# --- L1/L2: portable start, identity, ID ---------------------------------------------------------
Start-Process -FilePath $LabExe -WorkingDirectory $LegacyDir
Start-Sleep -Seconds 35
$ui = @(UiProcs)
$titles = @(Get-Process -Name $AppName -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | ForEach-Object { $_.MainWindowTitle })
Shot 'L01-portatil-tela-principal'
Check 'L1' 'Versao portatil x86 inicia e permanece aberta' ($ui.Count -gt 0) "processos=$($ui.Count)"
Check 'L1b' 'Janela principal com o nome UNITECH Remote Suporte' (@($titles | Where-Object { $_ -eq 'UNITECH Remote Suporte' }).Count -gt 0) ("titulos: " + ($titles -join ' | '))
$IdP = Invoke-Cli $LabExe @('--get-id')
Check 'L2' 'ID gerado na versao portatil' ($IdP -match '^\d{8,12}$') "id=$IdP"
python (Join-Path $RepoRoot 'unitech/tests/check_online.py') $LanIp $IdP *> (Join-Path $Logs 'check_online_portatil.log')
Check 'L2b' 'Portatil registrado e online no servidor (politica de administrador aplicada)' ($LASTEXITCODE -eq 0) (Get-Content (Join-Path $Logs 'check_online_portatil.log') -Tail 1)
CloseUi
AppProcs | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 3

# --- L3: optional installation -------------------------------------------------------------------
$inst = Start-Process -FilePath $LabExe -ArgumentList '--silent-install' -WorkingDirectory $LegacyDir -PassThru
if (-not $inst.WaitForExit(180000)) { Write-Host 'silent-install timeout'; Stop-Process -Id $inst.Id -Force -ErrorAction SilentlyContinue }
$svc = $null
for ($i = 0; $i -lt 90; $i++) { $svc = Get-Service -Name $AppName -ErrorAction SilentlyContinue; if ($svc -and $svc.Status -eq 'Running') { break }; Start-Sleep -Seconds 1 }
$cim = Get-CimInstance Win32_Service -Filter "Name='$AppName'"
$Exe = ''
if ($cim -and $cim.PathName -match '"?([^"]+\.exe)') { $Exe = $Matches[1] }
if (-not $Exe) { foreach ($c in @("${env:ProgramFiles(x86)}\$AppName\$AppName.exe", "$env:ProgramFiles\$AppName\$AppName.exe")) { if (Test-Path $c) { $Exe = $c } } }
Write-Host "Instalado em: '$Exe' servico: $($cim.PathName)"
if ($Exe) { Get-ChildItem (Split-Path $Exe) -ErrorAction SilentlyContinue | ForEach-Object { Write-Host ("  {0} {1}" -f $_.Name, $_.Length) } }
Check 'L3' 'Instalacao opcional: servico instalado, em execucao, inicio automatico, LocalSystem' ($svc -and $svc.Status -eq 'Running' -and $cim.StartMode -eq 'Auto' -and $cim.StartName -eq 'LocalSystem') "status=$($svc.Status) inicio=$($cim.StartMode) conta=$($cim.StartName) exibicao='$($cim.DisplayName)'"
$dllOk = $Exe -and (Test-Path (Join-Path (Split-Path $Exe) 'sciter.dll'))
Check 'L3b' 'sciter.dll presente na pasta instalada' ([bool]$dllOk) "pasta=$(if ($Exe) { Split-Path $Exe })"
$arp = @(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match 'UNITECH' })
Check 'L3c' 'Uma unica entrada em Programas e Recursos' ($arp.Count -eq 1) ("entradas: " + (($arp | ForEach-Object { $_.DisplayName }) -join ' | '))
if (-not $Exe) { $Exe = $LabExe }

# --- L4/L5: password, ID, server lock ------------------------------------------------------------
$Pw = 'Hm' + [Guid]::NewGuid().ToString('N').Substring(0, 12) + '#9'
$o3 = Invoke-Cli $Exe @('--password', $Pw)
Restart-Service -Name $AppName -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 30
$Id = Invoke-Cli $Exe @('--get-id')
Check 'L4' 'Senha permanente definida e ID do servico gerado' ($o3 -match 'Done' -and $Id -match '^\d{8,12}$') "senha='$o3' id=$Id"
python (Join-Path $RepoRoot 'unitech/tests/check_online.py') $LanIp $Id *> (Join-Path $Logs 'check_online.log')
Check 'L4b' 'Servico registrado e online no servidor' ($LASTEXITCODE -eq 0) (Get-Content (Join-Path $Logs 'check_online.log') -Tail 1)
Invoke-Cli $Exe @('--option', 'custom-rendezvous-server', 'servidor-nao-autorizado.example.net') | Out-Null
$sRedir = Invoke-Cli $Exe @('--option', 'custom-rendezvous-server')
Check 'L5' 'Servidor nao pode ser alterado pelo usuario (somente pela politica de administrador)' ($sRedir -match '127\.0\.0\.1' -and $sRedir -notmatch 'example') "servidor apos tentativa: '$sRedir'"

# --- L6: privileges ------------------------------------------------------------------------------
$qf = (& sc.exe qfailure $AppName) -join ' '
$srv = AppProcs | Where-Object { $_.CommandLine -match '--server' } | Select-Object -First 1
$own = if ($srv) { (Invoke-CimMethod -InputObject $srv -MethodName GetOwner) } else { $null }
Check 'L6' 'Captura (--server) como SYSTEM na sessao do usuario; recuperacao automatica configurada' ($srv -and $own.User -eq 'SYSTEM' -and $srv.SessionId -gt 0 -and $qf -match 'RESTART') "sessao=$($srv.SessionId) dono=$($own.User) recuperacao=$($qf -match 'RESTART')"

# --- L7: installed UI ----------------------------------------------------------------------------
Start-Process -FilePath $Exe
Start-Sleep -Seconds 25
Shot 'L02-instalado-tela-principal'
CloseUi

# --- L8: legacy -> legacy connection by ID and password ------------------------------------------
# Sciter command line: --connect <id> <password> (positional).
$n0 = PeerInfoCount
Start-Process -FilePath $Exe -ArgumentList '--connect', $Id, $Pw
Start-Sleep -Seconds 35
Shot 'L03-sessao-legacy-para-legacy'
$n1 = PeerInfoCount
Check 'L8' 'Conexao por ID e senha autenticada (Legacy x86 controla Legacy x86)' ($n1 -gt $n0 -and @(CmProcs).Count -gt 0) "sessoes autenticadas: $($n1 - $n0); janela de conexao no lado controlado: $(@(CmProcs).Count -gt 0)"
CloseUi; CloseCm

# --- L8b: wrong password is refused ---------------------------------------------------------------
$n0 = PeerInfoCount
Start-Process -FilePath $Exe -ArgumentList '--connect', $Id, 'SenhaErrada#123'
Start-Sleep -Seconds 25
Shot 'L03b-senha-incorreta'
$n1 = PeerInfoCount
Check 'L8b' 'Senha incorreta nao abre sessao' ($n1 -eq $n0) "sessoes autenticadas: $($n1 - $n0)"
CloseUi; CloseCm

# --- L9: modern x64 technician -> legacy x86 client ----------------------------------------------
$Modern = if ($ModernDist) { Join-Path $ModernDist 'UNITECH-Remote-Suporte-Portable-x64.exe' } else { '' }
if ($Modern -and (Test-Path $Modern)) {
    $n0 = PeerInfoCount
    Start-Process -FilePath $Modern -ArgumentList '--connect', $Id, '--password', $Pw
    Start-Sleep -Seconds 60
    Shot 'L04-sessao-moderno-x64-para-legacy'
    $n1 = PeerInfoCount
    Check 'L9' 'Interoperabilidade: tecnico moderno x64 controla cliente Legacy x86 (sessao autenticada)' ($n1 -gt $n0 -and @(CmProcs).Count -gt 0) "sessoes autenticadas: $($n1 - $n0); janela de conexao no lado controlado: $(@(CmProcs).Count -gt 0)"
    Get-Process | Where-Object { $_.ProcessName -match 'UNITECH|rustdesk' -and $_.Path -and ($_.Path -notlike "$(Split-Path $Exe)*") } | Stop-Process -Force -ErrorAction SilentlyContinue
    CloseUi; CloseCm
} else {
    Record 'L9' 'Interoperabilidade: tecnico moderno x64 controla cliente Legacy x86' 'REPROVADO' 'pacote moderno x64 nao encontrado'
}

# --- L10: file transfer session -------------------------------------------------------------------
$n0 = PeerInfoCount
Start-Process -FilePath $Exe -ArgumentList '--file-transfer', $Id, $Pw
Start-Sleep -Seconds 30
Shot 'L05-transferencia-de-arquivos'
$n1 = PeerInfoCount
Check 'L10' 'Sessao de transferencia de arquivos autenticada (Legacy x86)' ($n1 -gt $n0) "sessoes autenticadas: $($n1 - $n0)"
CloseUi; CloseCm

# --- L11: ID persistence -------------------------------------------------------------------------
Restart-Service -Name $AppName -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 25
$Id2 = Invoke-Cli $Exe @('--get-id')
Check 'L11' 'ID preservado apos reinicio do servico' (($Id -match '^\d{8,12}$') -and $Id2 -eq $Id) "antes=$Id depois=$Id2"

# --- L12: uninstall ------------------------------------------------------------------------------
$un = Start-Process -FilePath $Exe -ArgumentList '--uninstall' -PassThru
if (-not $un.WaitForExit(120000)) { Write-Host 'uninstall timeout'; Stop-Process -Id $un.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 10
$svcAfter = Get-Service -Name $AppName -ErrorAction SilentlyContinue
Check 'L12' 'Desinstalacao remove o servico e o programa' (-not $svcAfter -and ($Exe -eq $LabExe -or -not (Test-Path $Exe))) "servico_existe=$([bool]$svcAfter) exe_existe=$(Test-Path $Exe)"

# --- R1: network ---------------------------------------------------------------------------------
Stop-Job $Sampler | Out-Null
$tcp = @()
if (Test-Path (Join-Path $Logs 'tcp.csv')) { $tcp = Get-Content (Join-Path $Logs 'tcp.csv') | Sort-Object -Unique }
$allowed = '^(127\.|0\.0\.0\.0|::1|::|' + [regex]::Escape($LanIp) + ')'
$external = @($tcp | Where-Object { $_ -notmatch $allowed })
Check 'R1' 'Sem conexoes TCP fora do servidor de homologacao' ($external.Count -eq 0) ("destinos: " + ($tcp -join ' '))

Stop-Process -Id $hbbs.Id, $hbbr.Id -Force -ErrorAction SilentlyContinue
foreach ($view in '/reg:32', '/reg:64') { & reg.exe delete 'HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote' /f $view 2>$null | Out-Null }

# --- Client logs (printed: artifacts may not be reachable) ---------------------------------------
foreach ($root in @("$env:APPDATA\$AppName\log", "$env:windir\ServiceProfiles\LocalService\AppData\Roaming\$AppName\log", "$env:windir\System32\config\systemprofile\AppData\Roaming\$AppName\log", "$env:windir\SysWOW64\config\systemprofile\AppData\Roaming\$AppName\log")) {
    if (Test-Path $root) {
        Copy-Item -Recurse -Force $root (Join-Path $Logs (($root -replace '[:\\]', '_'))) -ErrorAction SilentlyContinue
        Get-ChildItem $root -Recurse -File | Sort-Object LastWriteTime | Select-Object -Last 6 | ForEach-Object {
            Write-Host "--- $($_.FullName) (final)"
            Get-Content $_.FullName -Tail 25 -ErrorAction SilentlyContinue | ForEach-Object { Write-Host ("   " + $_) }
        }
    }
}
Write-Host '--- hbbs.log (final) ---'
Get-Content (Join-Path $Logs 'hbbs.log') -Tail 25 -ErrorAction SilentlyContinue | ForEach-Object { Write-Host $_ }

# --- Report --------------------------------------------------------------------------------------
$required = @('L0', 'S1', 'L1', 'L1b', 'L2', 'L2b', 'L3', 'L3b', 'L3c', 'L4', 'L4b', 'L5', 'L6', 'L8', 'L8b', 'L9', 'L10', 'L11', 'L12', 'R1')
$missing = @($required | Where-Object { $id = $_; -not ($Results | Where-Object { $_.id -eq $id }) })
foreach ($m in $missing) { Record $m 'Teste obrigatorio nao executado' 'REPROVADO' '' }
$Results | ConvertTo-Json -Depth 3 | Set-Content -Encoding UTF8 (Join-Path $Out 'resultados.json')
$md = @('| ID | Teste | Resultado | Detalhe |', '|---|---|---|---|')
$md += $Results | ForEach-Object { "| $($_.id) | $($_.teste) | $($_.resultado) | $(($_.detalhe -replace '\|', '/')) |" }
$md | Set-Content -Encoding UTF8 (Join-Path $Out 'resultados.md')
if ($env:GITHUB_STEP_SUMMARY) { $md | Add-Content $env:GITHUB_STEP_SUMMARY }
$failed = @($Results | Where-Object { $required -contains $_.id -and $_.resultado -ne 'APROVADO' })
if ($failed.Count -gt 0) { Write-Host "REPROVADOS: $(($failed | ForEach-Object { $_.id }) -join ', ')"; exit 1 }
exit 0
