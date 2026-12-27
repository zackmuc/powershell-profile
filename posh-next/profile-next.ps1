# profile-next.ps1 - schnelle Startvariante (PROTOTYP, ersetzt das echte Profil NICHT)
# Testen:  pwsh -NoProfile -ExecutionPolicy Bypass -File .\Start-Konsole.ps1
#
# Idee: Beim Start passiert nur das Noetigste ueber .NET (keine Cmdlet-Module laden).
#  1. Der zuletzt gezeichnete Prompt kommt sofort aus einer Datei.
#  2. oh-my-posh wird geladen, sobald die Konsole auf Eingaben wartet, danach
#     zeichnet sich der Prompt einmal neu.
#  3. Theme-Manager und Reparatur laufen nur noch, wenn du sie aufrufst.
#  4. Wechselst du im Theme-Manager das Theme, uebernehmen offene Konsolen es
#     beim naechsten Prompt.
#  5. Einmal am Tag werden die Themes unsichtbar neu geladen (ThemeAutoUpdate.ps1).

$global:PoshNext = @{
  Data   = $(if ($env:POSHNEXT_DATA) { $env:POSHNEXT_DATA } else { [IO.Path]::Combine($HOME, '.posh-next') })   # Tests nehmen einen eigenen Ordner
  Root   = $PSScriptRoot
  Start  = [Diagnostics.Stopwatch]::GetTimestamp()
  Loaded = $false; Fcb = $false; Stamp = [DateTime]::MinValue; Name = ''; File = ''; LoadMs = 0; Error = ''
  AutoThemes = $true; NextThemeCheck = [DateTime]::MinValue   # taegliches Aktualisieren der Themes, $false schaltet es ab
}

function global:mythemes {
  # Eigenes Fenster: die Konsole bleibt benutzbar
  Start-Process pwsh -WindowStyle Hidden -ArgumentList '-NoLogo', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', "`"$($PoshNext.Root)\ThemeManager.ps1`""
}

# Liest das gewaehlte Theme, wenn sich active.json geaendert hat. Kostet sonst nur einen Dateistempel.
function global:Update-PoshNextTheme {
  Read-PoshNextTheme
  # Themes mit Bayern-Anzeige: Spieldaten bereitstellen (Fcb.ps1), sonst passiert hier nichts
  if ($PoshNext.Fcb -and $PoshNext.Loaded) {
    if (-not $global:Fcb) { . ([IO.Path]::Combine($PoshNext.Root, 'Fcb.ps1')) }
    Set-FcbEnv
  }
  # Bleibt die Konsole lange offen: hoechstens einmal je Stunde nachsehen, ob Themes oder Update-Pruefung faellig sind
  if ($PoshNext.Loaded -and [DateTime]::Now -ge $PoshNext.NextThemeCheck) { $PoshNext.NextThemeCheck = [DateTime]::Now.AddHours(1); Start-PoshThemeUpdate; Start-PoshUpdateCheck }
}
function global:Test-PoshNextFcb { $PoshNext.Fcb = [IO.File]::Exists($PoshNext.File) -and [IO.File]::ReadAllText($PoshNext.File).Contains('POSH_FCB') }
function global:Read-PoshNextTheme {
  $f = "$($PoshNext.Data)\active.json"
  $s = [IO.File]::GetLastWriteTimeUtc($f)
  if ($s -eq $PoshNext.Stamp -or -not [IO.File]::Exists($f)) { return }
  $PoshNext.Stamp = $s
  $j = [Text.Json.JsonDocument]::Parse([IO.File]::ReadAllText($f)).RootElement
  $PoshNext.Name = $j.GetProperty('Name').GetString(); $PoshNext.File = $j.GetProperty('File').GetString(); Test-PoshNextFcb
  # Neue Sitzungs-ID, sonst behaelt oh-my-posh das Theme aus seinem Sitzungs-Cache
  if ($PoshNext.Loaded) { $env:POSH_CONFIG = $PoshNext.File; $env:POSH_SESSION_ID = [guid]::NewGuid().ToString() }
}

function global:Initialize-PoshNext {
  if ($PoshNext.Loaded) { return }
  $PoshNext.Loaded = $true
  $sw = [Diagnostics.Stopwatch]::StartNew()
  try {
    # Pfad des generierten Init-Skripts merken; neu erzeugen, wenn oh-my-posh aktualisiert wurde
    $cache = "$($PoshNext.Data)\init-path.txt"; $key = ''
    foreach ($d in [IO.Directory]::GetDirectories('C:\Program Files\WindowsApps', 'ohmyposh.cli_*')) { $key += [IO.Path]::GetFileName($d) }
    $init = $null
    if ([IO.File]::Exists($cache)) { $c = [IO.File]::ReadAllLines($cache); if ($c.Count -eq 2 -and $c[0] -eq $key -and [IO.File]::Exists($c[1])) { $init = $c[1] } }
    if (-not $init) {
      $out = (oh-my-posh init pwsh --config $PoshNext.File) -join "`n"
      if ($out -match "&\s*'([^']+\.ps1)'") { $init = $Matches[1]; [IO.File]::WriteAllLines($cache, [string[]]@($key, $init)) }
    }
    $env:POSH_SESSION_ID = [guid]::NewGuid().ToString(); $env:POSH_CONFIG = $PoshNext.File
    & $init
    # Offizieller Haken von oh-my-posh: laeuft vor jedem Prompt
    Set-Alias -Name Set-PoshContext -Value Update-PoshNextTheme -Scope Global -Force
  } catch { $PoshNext.Error = "$_" }
  $PoshNext.LoadMs = $sw.ElapsedMilliseconds
}

# Datei mit dem letzten Prompt, passend zu Theme, Ordner und Fensterbreite
function global:Get-PoshNextPromptFile {
  $k = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes("$($PoshNext.File)|$($PWD.Path)")), 0, 6)
  "$($PoshNext.Data)\prompt-$k-$([Console]::WindowWidth).txt"
}
function global:prompt {
  # Platzhalter fuer den allerersten Prompt, bis oh-my-posh geladen ist
  $f = Get-PoshNextPromptFile
  $p = if ([IO.File]::Exists($f)) { [IO.File]::ReadAllText($f) } else { "$([char]27)[2m$($PWD.Path)$([char]27)[0m > " }
  # oh-my-posh laesst beim ersten Prompt die Leerzeile weg, sonst springt er danach eine Zeile hoch
  $p = $p.TrimStart("`n")
  # Gemerkte Uhrzeit durch die aktuelle ersetzen (nur 24-Stunden-Anzeige)
  $p = [regex]::Replace($p, '(?<![\d:;])([01]?\d|2[0-3]):[0-5]\d(:[0-5]\d)?(?![\d:]|\s*[AaPp][Mm])', { param($m) [DateTime]::Now.ToString($(if ($m.Groups[2].Success) { 'HH:mm:ss' } else { 'HH:mm' })) })
  Set-PSReadLineOption -ExtraPromptLineCount ($p.Split("`n").Count - 1)
  $PoshNext.FirstPromptMs = [int]([DateTime]::Now - [Diagnostics.Process]::GetCurrentProcess().StartTime).TotalMilliseconds
  $p
}

Update-PoshNextTheme
if (-not $PoshNext.File) {
  # Noch nichts gewaehlt: dein aktuelles Theme uebernehmen (nur lesen)
  $f = [IO.Path]::Combine($HOME, '.posh_last_theme.txt')
  if ([IO.File]::Exists($f)) { $PoshNext.File = [IO.File]::ReadAllText($f).Trim(); $PoshNext.Name = [IO.Path]::GetFileName($PoshNext.File) -replace '\.omp\.\w+$', ''; Test-PoshNextFcb }
}

# Startkarte: Zeile, Karte oder Dashboard
$PoshNext.Card = 'Dashboard'
. ([IO.Path]::Combine($PSScriptRoot, 'StartCard.ps1'))
[Console]::OutputEncoding = [Text.Encoding]::UTF8
try { [Console]::Write((Show-PoshCard $PoshNext.Card)); [Console]::Write((Get-PoshThemeNotice)) } catch { $PoshNext.Error = "$_" }
if ($PoshNext.File) {
  # Laedt oh-my-posh, sobald PSReadLine auf Eingaben wartet
  $null = Register-EngineEvent -SourceIdentifier PowerShell.OnIdle -MaxTriggerCount 1 -Action {
    Initialize-PoshNext
    try {
      [Console]::OutputEncoding = [Text.Encoding]::UTF8; [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
      $PoshNext.ReadyMs = [int]([DateTime]::Now - [Diagnostics.Process]::GetCurrentProcess().StartTime).TotalMilliseconds
      # Fuer den naechsten Start merken (hoechstens einmal am Tag je Ordner und Breite)
      $f = Get-PoshNextPromptFile
      if ([IO.File]::GetLastWriteTime($f).Date -ne [DateTime]::Today) {
        # Ohne Spielstand merken, sonst staende beim naechsten Start kurz ein alter da
        if ($global:Fcb) { $Fcb.Hide = $true }
        try { [IO.File]::WriteAllText($f, (prompt)) } finally { if ($global:Fcb) { $Fcb.Hide = $false } }
      }
      Start-PoshUpdateCheck
      Start-PoshThemeUpdate
    } catch { $PoshNext.Error = "$_" }
  }
}
$PoshNext.ProfileMs = [int][Diagnostics.Stopwatch]::GetElapsedTime($PoshNext.Start).TotalMilliseconds
