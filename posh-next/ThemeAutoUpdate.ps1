# ThemeAutoUpdate.ps1 - laedt einmal am Tag alle Themes neu. Die Konsole startet das unsichtbar.
# Die Sammlung (library.json) wird nur gelesen. Entfernte Themes bleiben aussen vor, und eine Fassung,
# die neuerdings eigene Befehle mitbringt, wird nicht uebernommen.
param([string]$Data)
if ($Data) { $env:POSHNEXT_DATA = $Data }
$lib = [IO.Path]::Combine($PSScriptRoot, 'ThemeLib.ps1')
. $lib
if (-not [IO.File]::Exists($LibFile)) { return }

$todo = @(([IO.File]::ReadAllText($LibFile) | ConvertFrom-Json).Themes | Where-Object { -not $_.Removed -and $_.Url -match '^https?://' -and $_.Url -notmatch '#theme-\d+\.omp\.' })
$res = @($todo | ForEach-Object -ThrottleLimit 6 -Parallel {
  . $using:lib
  try { $r = Update-ThemeFile $_ -KeepPreview; @{ Id = $_.Id; Name = $_.Name; State = $r.State } } catch { @{ Id = $_.Id; Name = $_.Name; State = 'fehlt' } }
})
# Gar nichts erreichbar (kein Netz): nichts vermerken, dann wird es in einer Stunde wieder versucht
if ($todo.Count -and -not @($res | Where-Object { $_.State -ne 'fehlt' }).Count) { return }

$changed = @($res | Where-Object { $_.State -eq 'geaendert' })
$blocked = @($res | Where-Object { $_.State -eq 'befehle' } | ForEach-Object Name)
# Wurde das aktive Theme geaendert, lesen offene Konsolen es beim naechsten Prompt neu
if ($changed.Count -and [IO.File]::Exists($ActiveFile)) {
  $active = ([IO.File]::ReadAllText($ActiveFile) | ConvertFrom-Json).Url
  if (@($todo | Where-Object { $_.Url -eq $active -and $_.Id -in $changed.Id }).Count) { [IO.File]::SetLastWriteTimeUtc($ActiveFile, [DateTime]::UtcNow) }
}
# Eine Zeile: Anzahl geaendert, Anzahl nicht erreichbar, nicht uebernommene Namen
[IO.File]::WriteAllText("$DataDir\themes-update.txt", "$($changed.Count)`t$(@($res | Where-Object { $_.State -eq 'fehlt' }).Count)`t$($blocked -join ', ')")
