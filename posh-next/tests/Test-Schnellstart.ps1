# Testet die gespeicherten Kartenbilder in einem eigenen Datenordner. Die echte Sammlung bleibt unberuehrt.
# Ohne Schwaerzen, denn beim Schwaerzen werden keine Kartenbilder benutzt. Es werden keine Bilder gespeichert.
param([string]$Out = "$env:TEMP\posh-next-schnell")
$real = "$HOME\.posh-next"; $data = "$Out\daten"
if ([IO.Directory]::Exists($data)) { [IO.Directory]::Delete($data, $true) }
foreach ($d in 'themes', 'previews') { [void][IO.Directory]::CreateDirectory("$data\$d") }
$was = if ([IO.File]::Exists("$real\library.json")) { (Get-FileHash "$real\library.json").Hash }
foreach ($d in 'themes', 'previews') { if ([IO.Directory]::Exists("$real\$d")) { Copy-Item "$real\$d\*" "$data\$d" -Exclude '*.card.*' } }
foreach ($f in 'library.json', 'active.json') { if ([IO.File]::Exists("$real\$f")) { Copy-Item "$real\$f" $data } }
$env:POSHNEXT_DATA = $data; $env:POSHNEXT_MASK = $null
try {
  foreach ($lauf in '1', '2', '3') {
    $env:POSHNEXT_LAUF = $lauf; [IO.File]::Delete("$Out\log$lauf.txt")
    # Lauf 3: ein Theme hat sich seit dem gespeicherten Bild geaendert
    if ($lauf -eq '3') { $script:changed = [IO.File]::ReadAllText("$Out\geaendert.txt"); [IO.File]::SetLastWriteTimeUtc((Get-Item "$data\themes\$changed.omp.*").FullName, [DateTime]::UtcNow.AddMinutes(1)) }
    $p = Start-Process pwsh -PassThru -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', "`"$PSScriptRoot\..\ThemeManager.ps1`"", '-Shot', "`"$Out`"", '-ShotScript', 'tests\Schnellstart-Ablauf.ps1'
    if (-not $p.WaitForExit(150000)) { $p.Kill(); "FEHLER Lauf ${lauf}: Zeitlimit" }
    if ([IO.File]::Exists("$Out\log$lauf.txt")) { [IO.File]::ReadAllLines("$Out\log$lauf.txt") } else { "FEHLER Lauf ${lauf}: kein Protokoll" }
  }
} finally {
  $env:POSHNEXT_DATA = $null; $env:POSHNEXT_LAUF = $null
  if ($was) { if ((Get-FileHash "$real\library.json").Hash -eq $was) { 'OK     Echte Sammlung unveraendert' } else { 'FEHLER Echte Sammlung wurde veraendert' } }
}
