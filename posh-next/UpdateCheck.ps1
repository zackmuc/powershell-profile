# UpdateCheck.ps1 - sucht nach Updates und merkt sich das Ergebnis in updates.txt.
# Laeuft unsichtbar im Hintergrund (hoechstens alle 4 Stunden). Installiert nichts.
# Zeilen: Name <Tab> Id <Tab> installiert <Tab> neu <Tab> Befehl
param([string]$Data = "$HOME\.posh-next")
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
try { [Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'BelowNormal' } catch {}
$file = "$Data\updates.txt"
# Nur eine Pruefung gleichzeitig: laeuft schon eine (Hintergrund oder poshupdate), warten und deren Ergebnis nehmen
$start = [DateTime]::Now
$lock = [Threading.Mutex]::new($false, "Local\posh-next-update-$($Data -replace '\W', '_')")
$mine = try { $lock.WaitOne(0) } catch [Threading.AbandonedMutexException] { $true }
if (-not $mine) {
  $mine = try { $lock.WaitOne(120000) } catch [Threading.AbandonedMutexException] { $true }
  if ([IO.File]::GetLastWriteTime($file) -ge $start) { if ($mine) { $lock.ReleaseMutex() }; return }
}
$old =@(if ([IO.File]::Exists($file)) { [IO.File]::ReadAllLines($file) })
$rows = [Collections.Generic.List[string]]::new(); $ok = 0

# PowerShell (Store) und oh-my-posh: neueste Version direkt beim Hersteller
$own = @(
  @{ Name = 'PowerShell'; Id = 'Microsoft.PowerShell'; Repo = 'PowerShell/PowerShell'; Cmd = 'winget upgrade --exact --id 9MZ1SNWT0N5D --source msstore' }
  @{ Name = 'oh-my-posh'; Id = 'JanDeDobbeleer.OhMyPosh'; Repo = 'JanDeDobbeleer/oh-my-posh'; Cmd = 'winget upgrade --exact --id JanDeDobbeleer.OhMyPosh' }
)
foreach ($o in $own) {
  try {
    $v = (Invoke-RestMethod "https://api.github.com/repos/$($o.Repo)/releases/latest" -TimeoutSec 20).tag_name -replace '^v', ''
    if ($v -notmatch '^\d+(\.\d+)+$') { throw "unerwartete Version $v" }
    $rows.Add("$($o.Name)`t$($o.Id)`t`t$v`t$($o.Cmd)"); $ok++
  } catch { $old | Where-Object { $_.Split("`t")[1] -eq $o.Id } | ForEach-Object { $rows.Add($_) } }
}

# Terminal Canary fehlt in winget: Version steht im Installer von Microsoft
$canary = 'Microsoft.WindowsTerminal.Canary'
try {
  $r = Invoke-WebRequest 'https://aka.ms/terminal-canary-installer' -TimeoutSec 20
  $x = if ($r.Content -is [byte[]]) { [Text.Encoding]::UTF8.GetString($r.Content) } else { $r.Content }
  if ($x -notmatch 'WindowsTerminalCanary_(\d+(\.\d+){3})_') { throw 'keine Version gefunden' }
  $rows.Add("Terminal Canary`t$canary`t`t$($Matches[1])`tZweimal neu starten: alle Fenster zu, öffnen, eine Minute warten, wieder zu und öffnen."); $ok++
} catch { $old | Where-Object { $_.Split("`t")[1] -eq $canary } | ForEach-Object { $rows.Add($_) } }

# Alles andere: winget
$skip = @($own.Id) + $canary
$out = @(try { winget upgrade --disable-interactivity 2>$null } catch { $global:LASTEXITCODE = 1 }); $code = $LASTEXITCODE
$found = foreach ($l in $out) {
  if ("$l" -match '^(?<n>.+?)\s+(?<id>[^\s.]+(\.[^\s.]+)+)\s+(?<a>(< )?\d\S*)\s+(?<b>\d\S*)\s+(winget|msstore)\s*$' -and $Matches.id -notin $skip) {
    "$($Matches.n)`t$($Matches.id)`t$($Matches.a)`t$($Matches.b)`twinget upgrade --exact --id $($Matches.id)"
  }
}
if ($found -or $code -in 0, -1978335189) { $ok++; $rows.Add("winget`twinget-ok`t`t`t") } # letzter Code: keine Updates vorhanden
else { $found = $old | Where-Object { $_.Split("`t")[1] -notin ($skip + 'winget-ok') } }
foreach ($f in $found) { $rows.Add($f) }

# Nur bei mindestens einer Antwort speichern, sonst bleibt der alte Stand
if ($ok) {
  $new = "$file.$PID.neu"; [IO.File]::WriteAllLines($new, $rows)
  # Die Datei kann kurz belegt sein (ein anderes Fenster liest sie gerade, Virenscanner): ein paar Mal versuchen
  foreach ($n in 1..25) { try { [IO.File]::Move($new, $file, $true); break } catch { Start-Sleep -Milliseconds 200 } }
  [IO.File]::Delete($new)   # nach gegluecktem Verschieben gibt es sie nicht mehr
}
# Reste frueherer Laeufe wegraeumen
foreach ($f in [IO.Directory]::GetFiles($Data, 'updates.txt.*.neu')) { if ([IO.File]::GetLastWriteTime($f) -lt [DateTime]::Now.AddMinutes(-10)) { try { [IO.File]::Delete($f) } catch {} } }
if ($mine) { $lock.ReleaseMutex() }
