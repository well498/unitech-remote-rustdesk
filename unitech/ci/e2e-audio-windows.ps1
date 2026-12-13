# UNITECH Remote - reprodução automatizada do chat de voz (GitHub Actions windows-2022).
#
# Ambiente: serviço de áudio do Windows ativado + cabo de áudio virtual VB-CABLE
# (CABLE Input = saída padrão, CABLE Output = microfone padrão). Um tom de 1 kHz tocado na
# saída padrão aparece no "microfone" dos dois lados. A sessão é real (ID + senha via HBBS/HBBR
# local); a chamada de voz é iniciada pelo atalho de teclado do próprio aplicativo
# (toggle_voice_call) e aceita pela automação de interface do Windows (UIA).
#
# Este teste comprova o FLUXO (dispositivos, captura, envio, recepção, decodificação e entrega
# ao dispositivo de saída) pelos registros do aplicativo. NÃO substitui o teste auditivo real.
param(
    [Parameter(Mandatory = $true)][string]$Dist,
    [Parameter(Mandatory = $true)][string]$ServerDir,
    [Parameter(Mandatory = $true)][string]$Out
)
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, UIAutomationClient, UIAutomationTypes

$Shots = Join-Path $Out 'capturas'; $Logs = Join-Path $Out 'logs'
New-Item -ItemType Directory -Force -Path $Out, $Shots, $Logs | Out-Null
$Results = New-Object System.Collections.ArrayList
$AppName = 'UNITECH-Remote'
$Exe = Join-Path $env:ProgramFiles "$AppName\$AppName.exe"
$Msi = Join-Path $Dist 'UNITECH-Remote-Suporte-Setup-x64.msi'

function Record([string]$Id, [string]$Name, [string]$Status, [string]$Detail = '') {
    [void]$Results.Add([pscustomobject]@{ id = $Id; teste = $Name; resultado = $Status; detalhe = $Detail })
    Write-Host ("[{0}] {1} {2} {3}" -f $Status, $Id, $Name, $Detail)
}
function Shot([string]$Name) {
    Start-Sleep -Milliseconds 800
    $b = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Left, $b.Top, 0, 0, $bmp.Size)
    $bmp.Save((Join-Path $Shots "$Name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $w = [int]($b.Width * 0.6); $h = [int]($b.Height * 0.6)
    $small = New-Object System.Drawing.Bitmap $w, $h
    $g2 = [System.Drawing.Graphics]::FromImage($small); $g2.DrawImage($bmp, 0, 0, $w, $h)
    $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
    $ep = New-Object System.Drawing.Imaging.EncoderParameters 1
    $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), 70L
    $ms = New-Object System.IO.MemoryStream; $small.Save($ms, $codec, $ep)
    Write-Host ("##CAPTURA {0} {1}" -f $Name, [Convert]::ToBase64String($ms.ToArray()))
    $g.Dispose(); $bmp.Dispose(); $g2.Dispose(); $small.Dispose(); $ms.Dispose()
}
function Invoke-AppCli([string[]]$CliArgs) {
    $f = [System.IO.Path]::GetTempFileName()
    Start-Process -FilePath $Exe -ArgumentList $CliArgs -RedirectStandardOutput $f -Wait -WindowStyle Hidden | Out-Null
    $o = Get-Content $f -Raw -ErrorAction SilentlyContinue; Remove-Item $f -ErrorAction SilentlyContinue
    if ($null -eq $o) { return '' } else { return $o.Trim() }
}
function Find-UiaButton([string]$Pattern) {
    $root = [System.Windows.Automation.AutomationElement]::RootElement
    $all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
    foreach ($e in $all) {
        try { if ($e.Current.Name -match $Pattern) { return $e } } catch {}
    }
    return $null
}
Add-Type -Namespace W -Name M -MemberDefinition @'
[DllImport("user32.dll")] public static extern void mouse_event(int f,int x,int y,int d,int e);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(System.IntPtr h);
'@
function Click-Element($e) {
    try {
        $p = $e.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern); $p.Invoke(); return 'invoke'
    } catch {
        try { $h = $e.Current.NativeWindowHandle; $w = [System.Windows.Automation.TreeWalker]::ControlViewWalker; $p2 = $e; while ($p2 -and $p2.Current.NativeWindowHandle -eq 0) { $p2 = $w.GetParent($p2) }; if ($p2) { [void][W.M]::SetForegroundWindow([IntPtr]$p2.Current.NativeWindowHandle) } } catch {}
        Start-Sleep -Milliseconds 300
        $r = $e.Current.BoundingRectangle
        $x = [int]($r.X + $r.Width / 2); $y = [int]($r.Y + $r.Height / 2)
        [void][W.M]::SetCursorPos($x, $y); Start-Sleep -Milliseconds 300
        [W.M]::mouse_event(2, 0, 0, 0, 0); Start-Sleep -Milliseconds 80; [W.M]::mouse_event(4, 0, 0, 0, 0); Start-Sleep -Milliseconds 400
        return "click@$x,$y"
    }
}
function Collect-AppLogs([string]$Tag) {
    $dest = Join-Path $Logs "app-$Tag"; New-Item -ItemType Directory -Force -Path $dest | Out-Null
    foreach ($root in @("$env:APPDATA\$AppName\log", "$env:windir\ServiceProfiles\LocalService\AppData\Roaming\$AppName\log", "$env:windir\System32\config\systemprofile\AppData\Roaming\$AppName\log")) {
        if (Test-Path $root) { Copy-Item -Recurse -Force $root (Join-Path $dest (($root -replace '[:\\]', '_'))) -ErrorAction SilentlyContinue }
    }
    return $dest
}

# --- 1. Áudio do Windows + cabo virtual ---------------------------------------------------------
foreach ($s in 'AudioEndpointBuilder', 'Audiosrv') { Set-Service $s -StartupType Automatic -ErrorAction SilentlyContinue; Start-Service $s -ErrorAction SilentlyContinue }
# VB-CABLE (gratuito), pacote oficial com SHA-256 conferido. O certificado do fabricante é
# confiado antes para o Windows não abrir a pergunta de instalação de driver.
$vbZip = Join-Path $Out 'vbcable.zip'; $vbDir = Join-Path $Out 'vbcable'
Invoke-WebRequest -Uri 'https://download.vb-audio.com/Download_CABLE/VBCABLE_Driver_Pack43.zip' -OutFile $vbZip
$vbHash = (Get-FileHash $vbZip -Algorithm SHA256).Hash
Write-Host "VBCABLE zip SHA-256: $vbHash"
if ($vbHash -ne '66FD0A4D9F4896FF41632B7E3D53892C085C4561F53E8AE8D0F0BC10EEDD1CDD') { Write-Host 'VBCABLE: hash diferente do esperado' }
Expand-Archive $vbZip -DestinationPath $vbDir -Force
Get-ChildItem $vbDir -Filter *.cat | ForEach-Object {
    $cert = (Get-AuthenticodeSignature $_.FullName).SignerCertificate
    if ($cert) {
        $store = New-Object System.Security.Cryptography.X509Certificates.X509Store 'TrustedPublisher', 'LocalMachine'
        $store.Open('ReadWrite'); $store.Add($cert); $store.Close()
        Write-Host "Certificado confiado: $($cert.Subject)"
    }
}
$setup = Start-Process (Join-Path $vbDir 'VBCABLE_Setup_x64.exe') -ArgumentList '-i', '-h' -PassThru
if (-not $setup.WaitForExit(120000)) { Write-Host 'VBCABLE setup: tempo esgotado'; Stop-Process -Id $setup.Id -Force -ErrorAction SilentlyContinue } else { Write-Host "VBCABLE setup: código $($setup.ExitCode)" }
Restart-Service Audiosrv -Force -ErrorAction SilentlyContinue
$endpoints = @()
for ($i = 0; $i -lt 30; $i++) {
    $endpoints = @(Get-PnpDevice -Class AudioEndpoint -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'OK' } | ForEach-Object { $_.FriendlyName })
    if ($endpoints.Count -ge 2) { break }; Start-Sleep 2
}
Get-PnpDevice -Class AudioEndpoint, MEDIA -ErrorAction SilentlyContinue | ForEach-Object { Write-Host ("dispositivo: {0} | {1} | {2}" -f $_.Class, $_.FriendlyName, $_.Status) }
Record 'A0' 'Dispositivos de áudio disponíveis (virtual)' ($(if (@($endpoints | Where-Object { $_ -match 'CABLE' }).Count -ge 2) { 'APROVADO' } else { 'REPROVADO' })) ($endpoints -join ' | ')

# Tom de teste 1 kHz, 16 bits, 48 kHz, 20 s, tocado em laço na saída padrão (CABLE Input).
$wav = Join-Path $Out 'tom-1khz.wav'
$sr = 48000; $secs = 20; $n = $sr * $secs
$ms = New-Object System.IO.MemoryStream; $bw = New-Object System.IO.BinaryWriter $ms
$bw.Write([Text.Encoding]::ASCII.GetBytes('RIFF')); $bw.Write([int](36 + $n * 2)); $bw.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt '))
$bw.Write([int]16); $bw.Write([int16]1); $bw.Write([int16]1); $bw.Write([int]$sr); $bw.Write([int]($sr * 2)); $bw.Write([int16]2); $bw.Write([int16]16)
$bw.Write([Text.Encoding]::ASCII.GetBytes('data')); $bw.Write([int]($n * 2))
for ($i = 0; $i -lt $n; $i++) { $bw.Write([int16](8000 * [Math]::Sin(2 * [Math]::PI * 1000 * $i / $sr))) }
$bw.Flush(); [IO.File]::WriteAllBytes($wav, $ms.ToArray()); $bw.Dispose()
$player = New-Object System.Media.SoundPlayer $wav
$player.PlayLooping()

# --- 2. Servidor local e cliente instalado ------------------------------------------------------
$SrvWork = Join-Path $Out 'servidor'; New-Item -ItemType Directory -Force -Path $SrvWork | Out-Null
$hbbs = Start-Process (Join-Path $ServerDir 'hbbs.exe') -ArgumentList '-r', '127.0.0.1:21117', '-k', '_' -WorkingDirectory $SrvWork -RedirectStandardOutput (Join-Path $Logs 'hbbs.log') -RedirectStandardError (Join-Path $Logs 'hbbs.err.log') -PassThru -WindowStyle Hidden
for ($i = 0; $i -lt 30 -and -not (Test-Path (Join-Path $SrvWork 'id_ed25519.pub')); $i++) { Start-Sleep 1 }
Start-Sleep 1
$hbbr = Start-Process (Join-Path $ServerDir 'hbbr.exe') -ArgumentList '-k', '_' -WorkingDirectory $SrvWork -RedirectStandardOutput (Join-Path $Logs 'hbbr.log') -RedirectStandardError (Join-Path $Logs 'hbbr.err.log') -PassThru -WindowStyle Hidden
$Key = (Get-Content (Join-Path $SrvWork 'id_ed25519.pub') -Raw).Trim()
$inst = Start-Process msiexec.exe -ArgumentList '/i', "`"$Msi`"", '/qn', '/norestart' -Wait -PassThru
Start-Sleep 15
# Política de administrador (HKLM, somente administradores gravam): único meio de trocar o servidor.
function Set-UnitechPolicy([string]$Server, [string]$PolicyKey) {
    $pk = 'HKLM:\SOFTWARE\Policies\UNITECH BRASIL\UNITECH Remote'
    New-Item -Path $pk -Force | Out-Null
    Set-ItemProperty -Path $pk -Name IdServer -Value $Server
    Set-ItemProperty -Path $pk -Name Key -Value $PolicyKey
}
Set-UnitechPolicy '127.0.0.1' $Key
$Pw = 'Hm' + [Guid]::NewGuid().ToString('N').Substring(0, 12) + '#9'
Invoke-AppCli @('--password', $Pw) | Out-Null
Restart-Service -Name $AppName -Force; Start-Sleep 20
$Id = Invoke-AppCli @('--get-id')
Record 'A1' 'Cliente instalado e registrado' ($(if ($inst.ExitCode -eq 0 -and $Id -match '^\d{8,12}$') { 'APROVADO' } else { 'REPROVADO' })) "id=$Id"

# Atalho Ctrl+M = ligar/desligar chamada de voz (configuração local do usuário técnico).
$cfgDir = Join-Path $env:APPDATA "$AppName\config"; New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null
$shortcuts = '{"enabled":true,"pass_through":false,"bindings":[{"action":"toggle_voice_call","mods":["primary"],"key":"m"}]}'
@"
[options]
keyboard-shortcuts = '$shortcuts'
"@ | Set-Content -Encoding UTF8 (Join-Path $cfgDir "${AppName}_local.toml")

# --- 3. Sessão + chamada de voz -----------------------------------------------------------------
# --- Privacidade do microfone do Windows (evidência + modo de teste) ---------------------------------
$micKeys = @(
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone\NonPackaged',
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone',
    'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy')
function Show-MicPrivacy([string]$Label) {
    foreach ($k in $micKeys) {
        $v = try { (Get-ItemProperty -Path $k -ErrorAction Stop | Select-Object Value, LetAppsAccessMicrophone | ConvertTo-Json -Compress) } catch { '(ausente)' }
        Write-Host "privacidade-microfone[$Label] $k = $v"
    }
}
Show-MicPrivacy 'antes'
function Set-MicPrivacy([string]$Mode) {
    foreach ($k in $micKeys[0..1]) { New-Item -Path $k -Force | Out-Null; Set-ItemProperty -Path $k -Name Value -Value $Mode }
    # A tela de Configurações notifica o serviço de consentimento; gravando o registro direto,
    # o serviço (camsvc) precisa ser reiniciado para valer.
    Restart-Service camsvc -Force -ErrorAction SilentlyContinue
    Show-MicPrivacy $Mode
}

function Open-VoiceCall([string]$Label) {
    $voiceItem = $null
    for ($t = 0; $t -lt 6 -and -not $voiceItem; $t++) {
        $chatBtn = $null
        for ($k = 0; $k -lt 10 -and -not $chatBtn; $k++) {
            $chatBtn = Find-UiaButton '^Chat$'
            if (-not $chatBtn) {
                $show = Find-UiaButton '^(Mostrar barra de ferramentas|Show Toolbar)$'
                if ($show) { Write-Host ("Barra de ferramentas: " + (Click-Element $show)) }
                Start-Sleep 3
            }
        }
        if ($chatBtn) { Write-Host ("[$Label] Chat: " + (Click-Element $chatBtn)) } else { Write-Host "[$Label] Chat: botão não encontrado" }
        Start-Sleep 3
        $voiceItem = Find-UiaButton '^(Chamada de voz|Voice call)$'
    }
    if ($voiceItem) { Write-Host ("[$Label] Chamada de voz: " + (Click-Element $voiceItem)) } else { Write-Host "[$Label] Chamada de voz: item não encontrado" }
    Start-Sleep 8
    $accept = $null
    for ($i = 0; $i -lt 10 -and -not $accept; $i++) { $accept = Find-UiaButton '^(Aceitar|Accept|Aceitar chamada)$'; if (-not $accept) { Start-Sleep 2 } }
    $accepted = $false
    for ($t = 0; $t -lt 3 -and $accept; $t++) {
        $how = Click-Element $accept; Start-Sleep 4
        $accept = Find-UiaButton '^(Aceitar|Accept)$'
        if (-not $accept) { $accepted = $true }
        Write-Host "[$Label] aceite tentativa $($t + 1): $how; ainda pendente=$([bool]$accept)"
    }
    return $accepted
}

function Close-VoiceCall([string]$Label) {
    $stop = Find-UiaButton '^(Encerrar chamada de voz|Stop voice call|Parar chamada de voz)$'
    if ($stop) { Write-Host ("[$Label] Encerrar chamada: " + (Click-Element $stop)); return $true }
    Write-Host "[$Label] Encerrar chamada: botão não encontrado"; return $false
}

# Soma um campo das linhas [audio-diag] de um processo a partir de um instante (UTC).
function Get-DiagSum([string]$Dir, [string]$Who, [string]$Field, [datetime]$SinceUtc) {
    $files = Get-ChildItem $Dir -Recurse -File -ErrorAction SilentlyContinue | Where-Object {
        if ($Who -eq 'tecnico') { $_.FullName -match 'AppData_Roaming' -and $_.FullName -notmatch 'systemprofile|LocalService' } else { $_.FullName -match 'systemprofile|LocalService' } }
    $sum = 0
    foreach ($f in $files) {
        foreach ($m in (Select-String -Path $f.FullName -Pattern '^\[(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)\.\d+ \+00:00\].*\[audio-diag\].*' -ErrorAction SilentlyContinue)) {
            $ts = [datetime]::ParseExact($m.Matches[0].Groups[1].Value, 'yyyy-MM-dd HH:mm:ss', $null)
            if ($ts -ge $SinceUtc -and $m.Line -match " $Field=(\d+)") { $sum += [int64]$Matches[1] }
        }
    }
    return $sum
}

Start-Process -FilePath $Exe -ArgumentList '--connect', $Id, '--password', $Pw
Start-Sleep 30
Shot 'a01-sessao-antes-da-chamada'

# Fase 1: privacidade do microfone NEGADA para aplicativos da área de trabalho (técnico).
Set-MicPrivacy 'Deny'
$ok1 = Open-VoiceCall 'negado'
Record 'A2' 'Chamada de voz iniciada e aceita (microfone do técnico bloqueado)' ($(if ($ok1) { 'APROVADO' } else { 'REPROVADO' })) ''
$warn = $null
for ($i = 0; $i -lt 10 -and -not $warn; $i++) { $warn = Find-UiaButton '^Microfone bloqueado$'; if (-not $warn) { Start-Sleep 2 } }
Shot 'a02-aviso-microfone-bloqueado'
Record 'A4' 'Aviso "Microfone bloqueado" exibido ao técnico quando o Windows nega o microfone' ($(if ($warn) { 'APROVADO' } else { 'REPROVADO' })) ''
$okBtn = Find-UiaButton '^OK$'; if ($okBtn) { Write-Host ("Fechar aviso: " + (Click-Element $okBtn)) }
$closed1 = Close-VoiceCall 'negado'
Start-Sleep 6

# Fase 2: privacidade PERMITIDA. O Windows mantém a negação enquanto o processo do técnico
# existir, então o técnico fecha e reabre o UNITECH Remote (reconexão) e inicia nova chamada.
Set-MicPrivacy 'Allow'
Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "$AppName.exe" -and $_.CommandLine -notmatch '--service|--server|--tray' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep 5
Start-Process -FilePath $Exe -ArgumentList '--connect', $Id, '--password', $Pw
Start-Sleep 30
$t2 = [datetime]::UtcNow
$ok2 = Open-VoiceCall 'permitido'
Record 'A5' 'Encerrar a chamada, reconectar a sessão e iniciar nova chamada' ($(if ($closed1 -and $ok2) { 'APROVADO' } else { 'REPROVADO' })) "encerrada=$closed1 nova=$ok2"
Start-Sleep 30
Shot 'a03-chamada-em-andamento'
$during = Collect-AppLogs 'durante-chamada'
$tTx = Get-DiagSum $during 'tecnico' 'tx_voice' $t2
$cRx = Get-DiagSum $during 'cliente' 'rx' $t2
$cOut = Get-DiagSum $during 'cliente' 'out_pcm' $t2
$cEnc = Get-DiagSum $during 'cliente' 'enc' $t2
$tRx = Get-DiagSum $during 'tecnico' 'rx' $t2
$tOut = Get-DiagSum $during 'tecnico' 'out_pcm' $t2
Record 'A6' 'Voz técnico -> cliente (contadores: enviado, recebido, reproduzido)' ($(if ($tTx -gt 0 -and $cRx -gt 0 -and $cOut -gt 0) { 'APROVADO' } else { 'REPROVADO' })) "tecnico.tx_voice=$tTx cliente.rx=$cRx cliente.out_pcm=$cOut"
Record 'A7' 'Voz cliente -> técnico (contadores: codificado, recebido, reproduzido)' ($(if ($cEnc -gt 0 -and $tRx -gt 0 -and $tOut -gt 0) { 'APROVADO' } else { 'REPROVADO' })) "cliente.enc=$cEnc tecnico.rx=$tRx tecnico.out_pcm=$tOut"
# Continuidade: o áudio precisa continuar chegando depois de 20 s de chamada (o "portão de
# silêncio" do RustDesk corta o envio após ~8 s de zeros absolutos; um corte assim passaria nos
# contadores acima).
$t2b = $t2.AddSeconds(20)
$cEnc2 = Get-DiagSum $during 'cliente' 'enc' $t2b
$tRx2 = Get-DiagSum $during 'tecnico' 'rx' $t2b
$cRx2 = Get-DiagSum $during 'cliente' 'rx' $t2b
Record 'A7b' 'Voz contínua nos dois sentidos após 20 s de chamada' ($(if ($cEnc2 -gt 0 -and $tRx2 -gt 0 -and $cRx2 -gt 0) { 'APROVADO' } else { 'REPROVADO' })) "cliente.enc=$cEnc2 tecnico.rx=$tRx2 cliente.rx=$cRx2 (a partir de 20 s)"

# Fase 3: microfone sem sinal (zeros absolutos), como a tecla de mudo do notebook: o dispositivo
# de gravação padrão é silenciado pela API de áudio do Windows (o tom continua tocando, e o cabo
# virtual devolve o áudio recebido, então só o mudo produz zeros). Os dois lados devem avisar.
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
[ComImport, Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IUnitechEndpointVolume {
  int RegisterControlChangeNotify(IntPtr p); int UnregisterControlChangeNotify(IntPtr p);
  int GetChannelCount(out uint c); int SetMasterVolumeLevel(float l, ref Guid g); int SetMasterVolumeLevelScalar(float l, ref Guid g);
  int GetMasterVolumeLevel(out float l); int GetMasterVolumeLevelScalar(out float l);
  int SetChannelVolumeLevel(uint n, float l, ref Guid g); int SetChannelVolumeLevelScalar(uint n, float l, ref Guid g);
  int GetChannelVolumeLevel(uint n, out float l); int GetChannelVolumeLevelScalar(uint n, out float l);
  int SetMute([MarshalAs(UnmanagedType.Bool)] bool m, ref Guid g); int GetMute([MarshalAs(UnmanagedType.Bool)] out bool m);
}
[ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IUnitechMMDevice { int Activate(ref Guid id, int ctx, IntPtr p, [MarshalAs(UnmanagedType.IUnknown)] out object o); }
[ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IUnitechMMDeviceEnumerator { int EnumAudioEndpoints(int f, int m, out IntPtr d); int GetDefaultAudioEndpoint(int f, int r, out IUnitechMMDevice e); }
[ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] public class UnitechMMDeviceEnumerator {}
public static class UnitechMicMute {
  public static bool Set(bool mute) {
    var en = (IUnitechMMDeviceEnumerator)new UnitechMMDeviceEnumerator();
    bool state = false;
    for (int role = 0; role < 3; role++) {
      IUnitechMMDevice d; Marshal.ThrowExceptionForHR(en.GetDefaultAudioEndpoint(1, role, out d));
      Guid iid = typeof(IUnitechEndpointVolume).GUID; object o;
      Marshal.ThrowExceptionForHR(d.Activate(ref iid, 23, IntPtr.Zero, out o));
      var v = (IUnitechEndpointVolume)o; Guid ctx = Guid.Empty;
      Marshal.ThrowExceptionForHR(v.SetMute(mute, ref ctx)); Marshal.ThrowExceptionForHR(v.GetMute(out state));
    }
    return state;
  }
}
"@
try { Write-Host ("Microfone padrão silenciado: " + [UnitechMicMute]::Set($true)) } catch { Write-Host "Falha ao silenciar o microfone: $_" }
$silentWarnClient = $null; $silentWarnTech = $null
for ($i = 0; $i -lt 15 -and -not ($silentWarnClient -and $silentWarnTech); $i++) {
    Start-Sleep 2
    if (-not $silentWarnClient) { $silentWarnClient = Find-UiaButton '^Microfone do cliente sem sinal$' }
    if (-not $silentWarnTech) { $silentWarnTech = Find-UiaButton '^Microfone sem sinal$' }
}
Shot 'a05-aviso-microfone-sem-sinal'
Record 'A8' 'Aviso quando o microfone do cliente entrega silêncio absoluto' ($(if ($silentWarnClient) { 'APROVADO' } else { 'REPROVADO' })) ''
foreach ($n in 1..3) { $okBtn = Find-UiaButton '^OK$'; if ($okBtn) { Write-Host ("Fechar aviso: " + (Click-Element $okBtn)); Start-Sleep 1 } }
$closed2 = Close-VoiceCall 'permitido'
try { [void][UnitechMicMute]::Set($false) } catch {}
Start-Sleep 5
Shot 'a04-chamada-encerrada'
$player.Stop()
Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "$AppName.exe" -and $_.CommandLine -notmatch '--service|--server|--tray' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep 3
$final = Collect-AppLogs 'final'

# --- 4. Evidências dos registros do aplicativo --------------------------------------------------
Write-Host '--- Linhas de áudio dos registros do aplicativo ---'
$audioLines = @(Get-ChildItem $final -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
    Select-String -Path $_.FullName -Pattern 'audio|Audio|voice|Voice|Input device|output device|CABLE|\[audio-diag\]|restart|Restart|VoiceCall|cm\.rs|ipc' -ErrorAction SilentlyContinue |
        ForEach-Object { "{0}: {1}" -f $_.Filename, $_.Line }
})
$audioLines | Select-Object -Last 200 | ForEach-Object { Write-Host $_ }
$audioLines | Set-Content -Encoding UTF8 (Join-Path $Out 'linhas-audio.txt')
Record 'A3' 'Registros de áudio coletados' 'INFORMATIVO' "linhas=$($audioLines.Count)"
$envLines = @(Get-ChildItem $final -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object { Get-Content $_.FullName -ErrorAction SilentlyContinue } | Where-Object { $_ -match '\[audio-env\]' } | Select-Object -Unique)
$envLines | ForEach-Object { Write-Host $_ }
# O diagnóstico precisa identificar o dispositivo REAL da captura (não só o padrão do Windows) e,
# com o microfone silenciado, apontar o mudo nesse dispositivo (parte antes de "|").
$realOk = @($envLines | Where-Object { $_ -match "dispositivo_real='CABLE Output[^']*' tipo=microfone id=\{0\.0\.1" })
$realMuted = @($envLines | Where-Object { ($_ -split '\|')[0] -match 'dispositivo_real=.*mudo_no_windows=SIM' })
$inconclusive = @($envLines | Where-Object { $_ -match 'inconclusivo' })
Record 'A9' 'Diagnóstico identifica o dispositivo real da captura (id, estado, mudo, volume) separado do padrão do Windows' ($(if ($realOk.Count -ge 2 -and $realMuted.Count -ge 1 -and $inconclusive.Count -eq 0) { 'APROVADO' } else { 'REPROVADO' })) "linhas=$($envLines.Count) real_identificado=$($realOk.Count) real_mudo=$($realMuted.Count) inconclusivos=$($inconclusive.Count)"
# Os dois avisos chegam à mesma janela de sessão quase ao mesmo tempo e o segundo substitui o
# primeiro na tela; a detecção do lado do técnico é conferida no registro dele.
$techSilent = @($audioLines | Where-Object { $_ -match 'io_loop\.rs.*digital silence' })
Record 'A8b' 'Detecção de silêncio absoluto no microfone do técnico (aviso exibido ou registrado)' ($(if ($silentWarnTech -or $techSilent.Count -gt 0) { 'APROVADO' } else { 'REPROVADO' })) "aviso_na_tela=$([bool]$silentWarnTech) registro=$($techSilent.Count)"

Stop-Process -Id $hbbs.Id, $hbbr.Id -Force -ErrorAction SilentlyContinue
Start-Process msiexec.exe -ArgumentList '/x', "`"$Msi`"", '/qn', '/norestart' -Wait | Out-Null
# Suíte de regressão obrigatória (unitech/docs/REGRESSAO-OBRIGATORIA.md): um teste removido ou que
# deixou de rodar reprova a execução, para nenhuma funcionalidade aprovada perder a cobertura.
$required = @('A0', 'A1', 'A2', 'A4', 'A5', 'A6', 'A7', 'A7b', 'A8', 'A8b', 'A9')
$missing = @($required | Where-Object { $id = $_; -not ($Results | Where-Object { $_.id -eq $id }) })
foreach ($m in $missing) { Record $m 'Teste obrigatório não executado' 'REPROVADO' '' }
$Results | ConvertTo-Json -Depth 3 | Set-Content -Encoding UTF8 (Join-Path $Out 'resultados-audio.json')
$md = @('| ID | Teste | Resultado | Detalhe |', '|---|---|---|---|') + ($Results | ForEach-Object { "| $($_.id) | $($_.teste) | $($_.resultado) | $(($_.detalhe -replace '\|', '/')) |" })
$md | Set-Content -Encoding UTF8 (Join-Path $Out 'resultados-audio.md')
if ($env:GITHUB_STEP_SUMMARY) { $md | Add-Content $env:GITHUB_STEP_SUMMARY }
$failed = @($Results | Where-Object { $_.resultado -eq 'REPROVADO' -or ($_.id -in $required -and $_.resultado -ne 'APROVADO') })
if ($failed.Count -gt 0) { Write-Host "REPROVADOS OU OBRIGATORIOS SEM APROVACAO: $(($failed | ForEach-Object { $_.id }) -join ', ')"; exit 1 }
exit 0
