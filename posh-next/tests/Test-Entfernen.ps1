# Testet das Entfernen und Zurueckholen einzelner Themes in einem eigenen Datenordner. Die echte Sammlung bleibt unberuehrt.
param([string]$Out = "$env:TEMP\posh-next-entfernen", [string]$Mode = 'Dark')
$real = "$HOME\.posh-next"; $data = "$Out\daten"
if ([IO.Directory]::Exists($data)) { [IO.Directory]::Delete($data, $true) }
foreach ($d in 'themes', 'previews') { [void][IO.Directory]::CreateDirectory("$data\$d") }
$was = if ([IO.File]::Exists("$real\library.json")) { (Get-FileHash "$real\library.json").Hash }
foreach ($d in 'themes', 'previews') { if ([IO.Directory]::Exists("$real\$d")) { Copy-Item "$real\$d\*" "$data\$d" } }
foreach ($f in 'library.json', 'active.json') { if ([IO.File]::Exists("$real\$f")) { Copy-Item "$real\$f" $data } }
[IO.File]::WriteAllText("$data\language.txt", 'de')
# Der Test beginnt ohne Entferntes, auch wenn in der echten Sammlung schon etwas entfernt ist
if ([IO.File]::Exists("$data\library.json")) {
  $lib = [IO.File]::ReadAllText("$data\library.json") | ConvertFrom-Json
  foreach ($t in $lib.Themes) { if ($t.Removed) { $t.Removed = $false } }
  if ($lib.PSObject.Properties['Deleted']) { $lib.Deleted = @() }
  # Zwei tote Beispiele anlegen, falls sie in der echten Sammlung schon geloescht sind
  foreach ($x in @(@('gbsfull', 'deadbeefdeadbeef'), @('gbslean', 'deadbeefdeadbee0'))) {
    if ($x[0] -in $lib.Themes.Name) { continue }
    $lib.Themes = @($lib.Themes) + [pscustomobject]@{ Id = $x[1]; Name = $x[0]; Url = "https://raw.githubusercontent.com/zackmuc/powershell-profile/posh-next/gibt-es-nicht-$($x[0]).omp.json"; Author = 'zackmuc'; Src = @('mine'); Fav = $false; Removed = $false }
  }
  [IO.File]::WriteAllText("$data\library.json", ($lib | ConvertTo-Json -Depth 5))
}
$env:POSHNEXT_DATA = $data; $env:POSHNEXT_MASK = '1'
try {
  foreach ($lauf in '1', '2', '3') {
    $env:POSHNEXT_LAUF = $lauf; [IO.File]::Delete("$Out\log$lauf.txt")
    $p = Start-Process pwsh -PassThru -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', "`"$PSScriptRoot\..\ThemeManager.ps1`"", '-Shot', "`"$Out`"", '-Mode', $Mode, '-ShotScript', 'tests\Entfernen-Ablauf.ps1'
    if (-not $p.WaitForExit(150000)) { $p.Kill(); "FEHLER Lauf ${lauf}: Zeitlimit" }
    if ([IO.File]::Exists("$Out\log$lauf.txt")) { [IO.File]::ReadAllLines("$Out\log$lauf.txt") } else { "FEHLER Lauf ${lauf}: kein Protokoll" }
  }
} finally {
  $env:POSHNEXT_DATA = $null; $env:POSHNEXT_LAUF = $null; $env:POSHNEXT_MASK = $null
  if ($was) { if ((Get-FileHash "$real\library.json").Hash -eq $was) { 'OK     Echte Sammlung unveraendert' } else { 'FEHLER Echte Sammlung wurde veraendert' } }
}
