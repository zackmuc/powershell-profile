# Testet die Themen-Seite als Quelle und den Umgang mit gleichen Namen und gleichem Inhalt.
# Braucht Netz. Eigener Datenordner, die echte Sammlung bleibt unberuehrt.
param([string]$Out = "$env:TEMP\posh-next-thema")
$real = "$HOME\.posh-next"; $data = "$Out\daten"
if ([IO.Directory]::Exists($Out)) { [IO.Directory]::Delete($Out, $true) }
foreach ($d in 'themes', 'previews') { [void][IO.Directory]::CreateDirectory("$data\$d") }
$was = if ([IO.File]::Exists("$real\library.json")) { (Get-FileHash "$real\library.json").Hash }
foreach ($d in 'themes', 'previews') { if ([IO.Directory]::Exists("$real\$d")) { Copy-Item "$real\$d\*" "$data\$d" -Exclude '*.card.*' } }
Copy-Item "$real\library.json" $data
# Der Test braucht die Themen-Seite als neue Quelle: in der Kopie alles herausnehmen, was schon von dort kam
$lib = [IO.File]::ReadAllText("$data\library.json") | ConvertFrom-Json
$topic = @($lib.Sources | Where-Object Kind -eq 'Themenseite' | ForEach-Object Id)
$lib.Sources = @($lib.Sources | Where-Object Kind -ne 'Themenseite'); $lib.Themes = @($lib.Themes | Where-Object { @($_.Src | Where-Object { $_ -notin $topic }).Count })
foreach ($x in $lib.Themes) { $x.Src = @($x.Src | Where-Object { $_ -notin $topic }) }
[IO.File]::WriteAllText("$data\library.json", ($lib | ConvertTo-Json -Depth 5))
[IO.File]::WriteAllText("$data\language.txt", 'de')
$env:POSHNEXT_DATA = $data; $env:POSHNEXT_MASK = '1'
try {
  $p = Start-Process pwsh -PassThru -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', "`"$PSScriptRoot\..\ThemeManager.ps1`"", '-Shot', "`"$Out`"", '-Mode', 'Dark', '-ShotScript', 'tests\Thema-Ablauf.ps1'
  if (-not $p.WaitForExit(400000)) { $p.Kill(); 'FEHLER Zeitlimit' }
  if ([IO.File]::Exists("$Out\log.txt")) { [IO.File]::ReadAllLines("$Out\log.txt") } else { 'FEHLER kein Protokoll' }
} finally {
  $env:POSHNEXT_DATA = $null; $env:POSHNEXT_MASK = $null
  if ($was) { if ((Get-FileHash "$real\library.json").Hash -eq $was) { 'OK     Echte Sammlung unveraendert' } else { 'FEHLER Echte Sammlung wurde veraendert' } }
}
