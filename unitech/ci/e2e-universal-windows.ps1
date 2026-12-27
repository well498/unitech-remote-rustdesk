# UNITECH Remote Suporte - single launcher (UNITECH-Remote-Suporte.exe) tests on windows-2022.
# ASCII only: Windows PowerShell 5 reads this file as ANSI.
# Validates engine selection, portable start and optional installation of both embedded engines.
# The host is Windows Server 2022 x64: Windows 7/8.1/x86 behaviour still needs real machines.
param(
    [Parameter(Mandatory = $true)][string]$Launcher,
    [Parameter(Mandatory = $true)][string]$Out
)
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$Shots = Join-Path $Out 'capturas'
New-Item -ItemType Directory -Force -Path $Out, $Shots | Out-Null
$Results = New-Object System.Collections.ArrayList
$AppName = 'UNITECH-Remote'
$ModernDir = Join-Path $env:LOCALAPPDATA 'unitech-remote'
$LegacyDir = Join-Path $env:LOCALAPPDATA 'unitech-remote-x86'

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
function Machine([string]$Path) {
    if (-not $Path -or -not (Test-Path $Path)) { return '' }
    $fs = [System.IO.File]::OpenRead($Path); $b = New-Object byte[] 4096; [void]$fs.Read($b, 0, 4096); $fs.Close()
    $pe = [BitConverter]::ToInt32($b, 0x3c)
    return ('0x{0:x}' -f [BitConverter]::ToUInt16($b, $pe + 4))
}
function AppProcs { Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "$AppName.exe" } }
function UiProcs { AppProcs | Where-Object { $_.CommandLine -notmatch '--service|--server|--tray|--cm' } }
function KillAll {
    Get-Process -Name $AppName, 'UNITECH-Remote-Suporte', 'RuntimeBroker_rustdesk' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3
}
function Start-Launcher([string]$Engine, [string[]]$LArgs) {
    if ($Engine) { $env:UNITECH_REMOTE_ENGINE = $Engine } else { Remove-Item Env:UNITECH_REMOTE_ENGINE -ErrorAction SilentlyContinue }
    if ($LArgs) { $p = Start-Process -FilePath $Launcher -ArgumentList $LArgs -PassThru } else { $p = Start-Process -FilePath $Launcher -PassThru }
    Remove-Item Env:UNITECH_REMOTE_ENGINE -ErrorAction SilentlyContinue
    return $p
}
function Wait-Service([int]$Sec) {
    for ($i = 0; $i -lt $Sec; $i++) { $s = Get-Service -Name $AppName -ErrorAction SilentlyContinue; if ($s -and $s.Status -eq 'Running') { return $s }; Start-Sleep -Seconds 1 }
    return (Get-Service -Name $AppName -ErrorAction SilentlyContinue)
}
function Installed-Exe {
    $cim = Get-CimInstance Win32_Service -Filter "Name='$AppName'"
    if ($cim -and $cim.PathName -match '"?([^"]+\.exe)') { return $Matches[1] }
    return ''
}
function Uninstall([string]$Exe) {
    if ($Exe -and (Test-Path $Exe)) {
        $un = Start-Process -FilePath $Exe -ArgumentList '--uninstall' -PassThru
        if (-not $un.WaitForExit(120000)) { Stop-Process -Id $un.Id -Force -ErrorAction SilentlyContinue }
        Start-Sleep -Seconds 10
    }
    KillAll
    return (-not (Get-Service -Name $AppName -ErrorAction SilentlyContinue))
}

# Keep the tests away from the production server: admin policy points to a local address.
foreach ($view in '/reg:32', '/reg:64') {
    & reg.exe add 'HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote' /v IdServer /t REG_SZ /d '127.0.0.1' /f $view | Out-Null
    & reg.exe add 'HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote' /v Key /t REG_SZ /d 'Q2hhdmVJbmNvcnJldGFQYXJhVGVzdGVVTklURUNIMDE=' /f $view | Out-Null
}

# --- U1: launcher binary -------------------------------------------------------------------------
$meta = (Get-Item $Launcher).VersionInfo
$len = (Get-Item $Launcher).Length
$sha = (Get-FileHash $Launcher -Algorithm SHA256).Hash.ToLower()
Check 'U1' 'Lancador unico x86 (PE32) com metadados UNITECH' ((Machine $Launcher) -eq '0x14c' -and $meta.ProductName -eq 'UNITECH Remote Suporte' -and $meta.CompanyName -eq 'UNITECH BRASIL') "machine=$(Machine $Launcher) produto='$($meta.ProductName)' tamanho_MB=$([math]::Round($len / 1MB, 1)) sha256=$sha"

# --- U2: automatic selection on Windows 10+/x64 -> modern engine ---------------------------------
[void](Start-Launcher '' @())
Start-Sleep -Seconds 50
$ui = @(UiProcs)
$path = ($ui | Select-Object -First 1).ExecutablePath
$titles = @(Get-Process -Name $AppName -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | ForEach-Object { $_.MainWindowTitle })
Shot 'U02-automatico-motor-moderno'
Check 'U2' 'Selecao automatica em Windows 10+/x64: motor moderno x64, portatil' ($ui.Count -gt 0 -and $path -like "$ModernDir\*" -and (Machine $path) -eq '0x8664') "caminho='$path' machine=$(Machine $path) titulos=$($titles -join ' | ')"
KillAll

# --- U3: optional installation through the launcher (modern engine) ------------------------------
$p = Start-Launcher '' @('--silent-install')
$svc = Wait-Service 180
$exeI = Installed-Exe
Check 'U3' 'Instalacao opcional pelo lancador (motor moderno): servico em execucao' ($svc -and $svc.Status -eq 'Running' -and (Machine $exeI) -eq '0x8664') "status=$($svc.Status) exe='$exeI' machine=$(Machine $exeI)"
Check 'U3b' 'Desinstalacao do motor moderno' (Uninstall $exeI) ''

# --- U4: legacy engine (forced on this x64 host; automatic on Windows 7/8.1 and 32-bit) ----------
[void](Start-Launcher 'x86' @())
Start-Sleep -Seconds 50
$ui = @(UiProcs)
$path = ($ui | Select-Object -First 1).ExecutablePath
$titles = @(Get-Process -Name $AppName -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | ForEach-Object { $_.MainWindowTitle })
Shot 'U04-motor-legado-x86'
Check 'U4' 'Motor legado x86 extraido em pasta propria e iniciado, portatil' ($ui.Count -gt 0 -and $path -like "$LegacyDir\*" -and (Machine $path) -eq '0x14c' -and (Test-Path (Join-Path $LegacyDir 'sciter.dll'))) "caminho='$path' machine=$(Machine $path) titulos=$($titles -join ' | ')"
Check 'U4b' 'Os dois motores nao misturam arquivos' (-not (Test-Path (Join-Path $ModernDir 'sciter.dll')) -and -not (Test-Path (Join-Path $LegacyDir 'flutter_windows.dll'))) ''
KillAll

# --- U5: optional installation through the launcher (legacy engine) ------------------------------
$p = Start-Launcher 'x86' @('--silent-install')
$svc = Wait-Service 180
$exeI = Installed-Exe
Check 'U5' 'Instalacao opcional pelo lancador (motor legado): servico em execucao' ($svc -and $svc.Status -eq 'Running' -and (Machine $exeI) -eq '0x14c' -and (Test-Path (Join-Path (Split-Path $exeI) 'sciter.dll'))) "status=$($svc.Status) exe='$exeI' machine=$(Machine $exeI)"
Check 'U5b' 'Desinstalacao do motor legado' (Uninstall $exeI) ''

# --- U6: Windows XP / Vista engine (forced on this host; automatic on Windows XP and Vista) -------
$XpDir = Join-Path $env:LOCALAPPDATA 'unitech-remote-xp'
$DiagFile = Join-Path $env:TEMP 'UNITECH-Remote-Suporte-diagnostico.txt'
Remove-Item $DiagFile -Force -ErrorAction SilentlyContinue
$env:UNITECH_REMOTE_DIAG = '1'
[void](Start-Launcher 'xp' @())
Start-Sleep -Seconds 50
$ui = @(UiProcs)
$path = ($ui | Select-Object -First 1).ExecutablePath
$titles = @(Get-Process -Name $AppName -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | ForEach-Object { $_.MainWindowTitle })
Shot 'U06-motor-xp'
Check 'U6' 'Motor Windows XP/Vista extraido em pasta propria e iniciado, portatil' ($ui.Count -gt 0 -and $path -like "$XpDir\*" -and (Machine $path) -eq '0x14c' -and (Test-Path (Join-Path $XpDir 'sciter.dll'))) "caminho='$path' machine=$(Machine $path) titulos=$($titles -join ' | ')"
$env:UNITECH_REMOTE_DIAG = $null
$diag = if (Test-Path $DiagFile) { Get-Content $DiagFile -Raw } else { '' }
Write-Host "--- diagnostico`n$diag"
Check 'U6b' 'Diagnostico de inicializacao registra motor escolhido e motor em execucao' ($diag -match 'motor escolhido xp' -and $diag -match 'motor continua em execucao' -and $diag -notmatch 'ERRO') "bytes=$($diag.Length)"
KillAll

foreach ($view in '/reg:32', '/reg:64') { & reg.exe delete 'HKLM\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote' /f $view 2>$null | Out-Null }

$required = @('U1', 'U2', 'U3', 'U3b', 'U4', 'U4b', 'U5', 'U5b', 'U6', 'U6b')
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
