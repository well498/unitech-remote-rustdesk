# UNITECH Remote Suporte - teste de ATUALIZAÇÃO no Windows.
# Instala a versão publicada anterior (MSI do GitHub Releases), cria ID e senha permanente,
# instala por cima a versão nova e confere: uma única instalação registrada, mesmo serviço,
# mesma pasta, mesmo ID, configuração preservada e atalhos com o nome novo (sem os antigos).
param(
    [Parameter(Mandatory = $true)][string]$Dist,
    [Parameter(Mandatory = $true)][string]$Out,
    [string]$PreviousTag = 'v0.1.2-alpha',
    [string]$PreviousMsi = 'UNITECH-Remote-Setup-x64.msi'
)
$ErrorActionPreference = 'Continue'
New-Item -ItemType Directory -Force -Path $Out | Out-Null
$Results = New-Object System.Collections.ArrayList
function Record([string]$Id, [string]$Name, [string]$Status, [string]$Detail = '') {
    [void]$Results.Add([pscustomobject]@{ id = $Id; teste = $Name; resultado = $Status; detalhe = $Detail })
    Write-Host ("[{0}] {1} {2} {3}" -f $Status, $Id, $Name, $Detail)
}
function Check([string]$Id, [string]$Name, [bool]$Ok, [string]$Detail = '') { Record $Id $Name ($(if ($Ok) { 'APROVADO' } else { 'REPROVADO' })) $Detail }

$AppName = 'UNITECH-Remote'
$InstallDir = Join-Path $env:ProgramFiles $AppName
$Exe = Join-Path $InstallDir "$AppName.exe"
$NewMsi = Join-Path $Dist 'UNITECH-Remote-Suporte-Setup-x64.msi'
function Invoke-AppCli([string[]]$CliArgs) {
    $f = [System.IO.Path]::GetTempFileName()
    Start-Process -FilePath $Exe -ArgumentList $CliArgs -RedirectStandardOutput $f -Wait -WindowStyle Hidden | Out-Null
    $o = Get-Content $f -Raw -ErrorAction SilentlyContinue
    Remove-Item $f -ErrorAction SilentlyContinue
    if ($null -eq $o) { return '' } else { return $o.Trim() }
}
function ArpEntries {
    foreach ($root in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') {
        Get-ChildItem $root -ErrorAction SilentlyContinue | ForEach-Object { Get-ItemProperty $_.PSPath } |
            Where-Object { $_.DisplayName -match 'UNITECH' } | ForEach-Object { "$($_.DisplayName) | $($_.DisplayVersion) | $($_.PSChildName)" }
    }
}
function Shortcuts {
    $dirs = @("$env:ProgramData\Microsoft\Windows\Start Menu\Programs", "$env:PUBLIC\Desktop", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Startup")
    Get-ChildItem $dirs -Recurse -Filter '*.lnk' -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'UNITECH' } | ForEach-Object { $_.FullName }
}
function WaitService { for ($i = 0; $i -lt 60; $i++) { $s = Get-Service -Name $AppName -ErrorAction SilentlyContinue; if ($s -and $s.Status -eq 'Running') { return $s }; Start-Sleep 1 }; return $s }

# --- 1. Versão anterior ------------------------------------------------------------------------------
$oldMsi = Join-Path $Out $PreviousMsi
Invoke-WebRequest -Uri "https://github.com/well498/unitech-remote-rustdesk/releases/download/$PreviousTag/$PreviousMsi" -OutFile $oldMsi
$p = Start-Process msiexec.exe -ArgumentList '/i', "`"$oldMsi`"", '/qn', '/norestart', '/l*v', "`"$Out\msi-anterior.log`"" -Wait -PassThru
WaitService | Out-Null
Start-Sleep 15
$pw = 'Up' + [Guid]::NewGuid().ToString('N').Substring(0, 12) + '#7'
Invoke-AppCli @('--password', $pw) | Out-Null
Start-Sleep 5
$id1 = Invoke-AppCli @('--get-id')
$arp1 = @(ArpEntries); $lnk1 = @(Shortcuts)
$cfg = Get-ChildItem "$env:windir\ServiceProfiles\LocalService\AppData\Roaming\$AppName\config", "$env:windir\System32\config\systemprofile\AppData\Roaming\$AppName\config" -Filter "$AppName*.toml" -ErrorAction SilentlyContinue
$salt1 = ($cfg | Where-Object { $_.Name -eq "$AppName.toml" } | Select-Object -First 1 | ForEach-Object { (Select-String -Path $_.FullName -Pattern '^salt' | Select-Object -First 1).Line })
Record 'U0' "Versão anterior $PreviousTag instalada" ($(if ($p.ExitCode -eq 0 -and $id1 -match '^\d{8,12}$') { 'APROVADO' } else { 'REPROVADO' })) "exit=$($p.ExitCode) id=$id1 arp=$($arp1 -join ' ; ') atalhos=$($lnk1.Count)"

# --- 2. Versão nova por cima -------------------------------------------------------------------------
$p2 = Start-Process msiexec.exe -ArgumentList '/i', "`"$NewMsi`"", '/qn', '/norestart', '/l*v', "`"$Out\msi-nova.log`"" -Wait -PassThru
$svc = WaitService
Start-Sleep 15
$id2 = Invoke-AppCli @('--get-id')
$arp2 = @(ArpEntries); $lnk2 = @(Shortcuts)
$salt2 = ($cfg | Where-Object { $_.Name -eq "$AppName.toml" } | Select-Object -First 1 | ForEach-Object { (Select-String -Path $_.FullName -Pattern '^salt' | Select-Object -First 1).Line })
$services = @(Get-Service | Where-Object { $_.Name -match 'UNITECH' })
$meta = (Get-Item $Exe -ErrorAction SilentlyContinue).VersionInfo

Check 'U1' 'Atualização pelo MSI concluída' ($p2.ExitCode -eq 0) "exit=$($p2.ExitCode)"
Check 'U2' 'Uma única instalação registrada (sem duplicação)' ($arp2.Count -eq 1) ($arp2 -join ' ; ')
Check 'U3' 'Nome exibido em Programas e Recursos: UNITECH Remote Suporte' ($arp2.Count -eq 1 -and $arp2[0] -match '^UNITECH Remote Suporte \|') ($arp2 -join ' ; ')
Check 'U4' 'Mesmo serviço (UNITECH-Remote), em execução, sem serviço duplicado' ($svc -and $svc.Status -eq 'Running' -and $services.Count -eq 1) (($services | ForEach-Object { "$($_.Name)=$($_.Status)" }) -join ' ')
Check 'U5' 'Mesma pasta e mesmo executável interno' ((Test-Path $Exe) -and $meta.ProductName -eq 'UNITECH Remote Suporte') "exe=$Exe produto='$($meta.ProductName)'"
Check 'U6' 'ID preservado' ($id1 -match '^\d{8,12}$' -and $id2 -eq $id1) "antes=$id1 depois=$id2"
Check 'U7' 'Configuração preservada (mesmo salt da senha permanente)' ($salt1 -and $salt2 -eq $salt1) "antes='$salt1' depois='$salt2'"
$old = @($lnk2 | Where-Object { (Split-Path $_ -Leaf) -match '^UNITECH-Remote( Tray)?\.lnk$|^Uninstall UNITECH-Remote\.lnk$' })
$new = @($lnk2 | Where-Object { (Split-Path $_ -Leaf) -match 'UNITECH Remote Suporte' })
Check 'U8' 'Atalhos com o nome novo e sem atalhos antigos' ($new.Count -gt 0 -and $old.Count -eq 0) ("atalhos: " + ($lnk2 | ForEach-Object { Split-Path $_ -Leaf }) -join ', ')

Start-Process msiexec.exe -ArgumentList '/x', "`"$NewMsi`"", '/qn', '/norestart' -Wait | Out-Null
# Suíte de regressão obrigatória (unitech/docs/REGRESSAO-OBRIGATORIA.md): um teste removido ou que
# deixou de rodar reprova a execução, para nenhuma funcionalidade aprovada perder a cobertura.
$required = @('U0', 'U1', 'U2', 'U3', 'U4', 'U5', 'U6', 'U7', 'U8')
$missing = @($required | Where-Object { $id = $_; -not ($Results | Where-Object { $_.id -eq $id }) })
foreach ($m in $missing) { Record $m 'Teste obrigatório não executado' 'REPROVADO' '' }
$Results | ConvertTo-Json -Depth 3 | Set-Content -Encoding UTF8 (Join-Path $Out 'resultados-atualizacao.json')
$md = @('| ID | Teste | Resultado | Detalhe |', '|---|---|---|---|') + ($Results | ForEach-Object { "| $($_.id) | $($_.teste) | $($_.resultado) | $(($_.detalhe -replace '\|', '/')) |" })
$md | Set-Content -Encoding UTF8 (Join-Path $Out 'resultados-atualizacao.md')
if ($env:GITHUB_STEP_SUMMARY) { $md | Add-Content $env:GITHUB_STEP_SUMMARY }
$failed = @($Results | Where-Object { $_.resultado -eq 'REPROVADO' -or ($_.id -in $required -and $_.resultado -ne 'APROVADO') })
if ($failed.Count -gt 0) { Write-Host "REPROVADOS OU OBRIGATÓRIOS SEM APROVAÇÃO: $(($failed | ForEach-Object { $_.id }) -join ', ')"; exit 1 }
exit 0
