# Testet das taegliche Aktualisieren: was es aendert, wann es startet und was es meldet. Braucht Netz.
# Eigener Datenordner, die echte Sammlung bleibt unberuehrt.
param([string]$Out = "$env:TEMP\posh-next-tag")
$root = [IO.Path]::GetDirectoryName($PSScriptRoot); $real = "$HOME\.posh-next"
if ([IO.Directory]::Exists($Out)) { [IO.Directory]::Delete($Out, $true) }
foreach ($d in 'themes', 'previews') { [void][IO.Directory]::CreateDirectory("$Out\$d") }
$was = if ([IO.File]::Exists("$real\library.json")) { (Get-FileHash "$real\library.json").Hash }
function Check([string]$n, [bool]$ok, $info = '') { $(if ($ok) { 'OK     ' } else { 'FEHLER ' }) + $n + $(if ("$info") { "  [$info]" }) }
$env:POSHNEXT_DATA = $Out
try {
  . "$root\ThemeLib.ps1"
  $base = 'https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes'
  $old = '{ "blocks": [ { "type": "prompt", "segments": [ { "type": "path", "style": "plain", "template": "veraltet " } ] } ] }'
  $mk = { param($name, $url, $text, $removed)
    $t = New-ThemeItem $name $url 'test'
    [IO.File]::WriteAllText("$ThemeDir\$($t.Id).omp.json", $text); [IO.File]::WriteAllText("$PreviewDir\$($t.Id).svg", 'x')
    $t | Add-Member Removed ([bool]$removed); $t }
  $changed = & $mk 'agnoster' "$base/agnoster.omp.json" $old
  $same = & $mk 'atomic' "$base/atomic.omp.json" (Get-ThemeText "$base/atomic.omp.json")
  $gone = & $mk 'weg' 'https://raw.githubusercontent.com/zackmuc/powershell-profile/posh-next/gibt-es-nicht.omp.json' $old
  $removed = & $mk 'aliens' "$base/aliens.omp.json" $old $true
  $lib = { param($list) [IO.File]::WriteAllText($LibFile, (@{ Sources = @(); Themes = @($list) } | ConvertTo-Json -Depth 5)) }
  & $lib $changed, $same, $gone, $removed
  [IO.File]::WriteAllText($ActiveFile, (@{ Name = 'agnoster'; Url = $changed.Url; File = "$ThemeDir\$($changed.Id).omp.json" } | ConvertTo-Json))
  [IO.File]::SetLastWriteTimeUtc($ActiveFile, [DateTime]::UtcNow.AddDays(-2))
  $hash = (Get-FileHash $LibFile).Hash
  $run = { pwsh -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$root\ThemeAutoUpdate.ps1" -Data $Out }
  $text = { param($t) [IO.File]::ReadAllText("$ThemeDir\$($t.Id).omp.json") }
  $svg = { param($t) [IO.File]::Exists("$PreviewDir\$($t.Id).svg") }

  & $run
  Check 'Geaendertes Theme ist neu, seine Vorschau wird neu gezeichnet' ((& $text $changed) -notmatch 'veraltet' -and -not (& $svg $changed))
  Check 'Unveraendertes behaelt seine Vorschau' (& $svg $same)
  Check 'Nicht erreichbares bleibt' ((& $text $gone) -eq $old -and (& $svg $gone))
  Check 'Entferntes wird nicht angefasst' ((& $text $removed) -eq $old -and (& $svg $removed))
  Check 'Sammlung wird nur gelesen' ((Get-FileHash $LibFile).Hash -eq $hash)
  Check 'Offene Konsolen lesen das aktive Theme neu' ([IO.File]::GetLastWriteTimeUtc($ActiveFile) -gt [DateTime]::UtcNow.AddMinutes(-5))
  Check 'Ergebnis vermerkt' ([IO.File]::ReadAllText("$Out\themes-update.txt") -eq "1`t1`t") ([IO.File]::ReadAllText("$Out\themes-update.txt") -replace "`t", ' | ')

  # ---- Ausloeser und Meldung, wie in der Konsole
  $global:PoshNext = @{ Data = $Out; Root = $root; AutoThemes = $true }
  . "$root\StartCard.ps1"
  $note = Get-PoshThemeNotice
  Check 'Meldung nach der Startkarte' ($note -match '1 Theme wurde aktualisiert') ($note -replace "`e\[[\d;]*m|`n", '').Trim()
  Check 'Die Meldung kommt nur einmal' (-not (Get-PoshThemeNotice))
  $try = "$Out\themes-versuch.txt"; $done = "$Out\themes-update.txt"
  Start-PoshThemeUpdate
  Check 'Frisch aktualisiert: nichts startet' (-not [IO.File]::Exists($try))
  [IO.File]::SetLastWriteTime($done, [DateTime]::Now.AddHours(-21))
  $PoshNext.AutoThemes = $false; Start-PoshThemeUpdate
  Check 'Abgeschaltet: nichts startet' (-not [IO.File]::Exists($try))
  $PoshNext.AutoThemes = $true
  $sw = [Diagnostics.Stopwatch]::StartNew(); Start-PoshThemeUpdate; $ms = $sw.ElapsedMilliseconds
  Check 'Aelter als 20 Stunden: startet unsichtbar, die Konsole wartet nicht' ([IO.File]::Exists($try) -and $ms -lt 1500) "$ms ms"
  $first = [IO.File]::GetLastWriteTimeUtc($try); Start-PoshThemeUpdate
  Check 'Eine zweite Konsole startet nichts doppelt' ([IO.File]::GetLastWriteTimeUtc($try) -eq $first)
  $w = [Diagnostics.Stopwatch]::StartNew()
  while ([IO.File]::GetLastWriteTime($done) -lt [DateTime]::Now.AddHours(-1) -and $w.Elapsed.TotalSeconds -lt 60) { Start-Sleep -Milliseconds 300 }
  Check 'Der gestartete Lauf wird fertig' ([IO.File]::GetLastWriteTime($done) -gt [DateTime]::Now.AddMinutes(-2)) "$([int]$w.Elapsed.TotalSeconds) s"

  # ---- Kein Netz: nichts vermerken, damit es bald wieder versucht wird
  & $lib $gone; [IO.File]::Delete($done); & $run
  Check 'Gar nichts erreichbar: kein Vermerk' (-not [IO.File]::Exists($done))
} finally {
  $env:POSHNEXT_DATA = $null
  if ($was) { Check 'Echte Sammlung unveraendert' ((Get-FileHash "$real\library.json").Hash -eq $was) }
}
