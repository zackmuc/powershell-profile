# Testet "Quellen verwalten" (pruefen und entfernen) in einem eigenen Datenordner. Die echte Sammlung bleibt unberuehrt.
param([string]$Out = "$env:TEMP\posh-next-quellen", [string]$Mode = 'Dark')
$real = "$HOME\.posh-next"; $data = "$Out\daten"
if ([IO.Directory]::Exists($data)) { [IO.Directory]::Delete($data, $true) }
foreach ($d in 'themes', 'previews') { [void][IO.Directory]::CreateDirectory("$data\$d") }
[IO.File]::WriteAllText("$data\language.txt", 'de')
$env:POSHNEXT_DATA = $data; $was = if ([IO.File]::Exists("$real\library.json")) { (Get-FileHash "$real\library.json").Hash }
try {
  . "$PSScriptRoot\..\ThemeLib.ps1"
  # Vorhandene Dateien als Vorrat kopieren, spart Downloads
  foreach ($d in 'themes', 'previews') { if ([IO.Directory]::Exists("$real\$d")) { Copy-Item "$real\$d\*" "$data\$d" } }
  $base = 'https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh'
  $repo = Find-Themes 'https://github.com/JanDeDobbeleer/oh-my-posh'
  $row = { param($t, $src, $fav) @{ Id = $t.Id; Name = $t.Name; Url = $t.Url; Author = $t.Author; Src = @($src); Fav = [bool]$fav } }
  # Das letzte Theme fehlt absichtlich: die Pruefung muss es als "noch nicht uebernommen" zaehlen
  $themes = @($repo.Items | Select-Object -SkipLast 1 | ForEach-Object { & $row $_ $(if ($_.Name -eq 'amro') { 'mine', 'off' } else { 'off' }) ($_.Name -eq 'atomic') })
  $dead = New-ThemeItem 'gibt-es-nicht' "$base/main/themes/gibt-es-nicht.omp.json" 'JanDeDobbeleer'
  $dead2 = New-ThemeItem 'einzel-tot' "$base/main/themes/einzel-tot.omp.json" 'JanDeDobbeleer'
  $live = New-ThemeItem 'einzel-ok' "$base/refs/heads/main/themes/jandedobbeleer.omp.json" 'JanDeDobbeleer'
  $themes += (& $row $dead 'mine'), (& $row $dead2 'einzeltot'), (& $row $live 'einzel')
  $sources = @(
    @{ Id = 'mine'; Title = 'Meine Sammlung'; Kind = 'Sammlung'; Url = $null }
    @{ Id = 'off'; Title = 'oh-my-posh (offiziell)'; Kind = 'GitHub-Repo'; Url = $repo.Url }
    @{ Id = 'einzel'; Title = 'einzel-ok.omp.json'; Kind = 'Einzelnes Theme'; Url = $live.Url }
    @{ Id = 'einzeltot'; Title = 'einzel-tot.omp.json'; Kind = 'Einzelnes Theme'; Url = $dead2.Url }
    @{ Id = 'tot'; Title = 'geloeschtes-repo'; Kind = 'GitHub-Repo'; Url = 'https://github.com/JanDeDobbeleer/dieses-repo-gibt-es-nicht' }
    @{ Id = 'host'; Title = 'themes.invalid'; Kind = 'Webseite'; Url = 'https://themes.invalid/liste' })
  [IO.File]::WriteAllText("$data\library.json", (@{ Sources = $sources; Themes = $themes } | ConvertTo-Json -Depth 5))
  $act = $repo.Items | Where-Object Name -eq 'night-owl'
  [IO.File]::WriteAllText("$data\active.json", (@{ Name = $act.Name; Url = $act.Url; File = "$data\themes\$($act.Id).omp.json" } | ConvertTo-Json))
  foreach ($lauf in '1', '2', '3') {
    $env:POSHNEXT_LAUF = $lauf; [IO.File]::Delete("$Out\log$lauf.txt")
    $p = Start-Process pwsh -PassThru -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', "`"$PSScriptRoot\..\ThemeManager.ps1`"", '-Shot', "`"$Out`"", '-Mode', $Mode, '-ShotScript', 'tests\Quellen-Ablauf.ps1'
    if (-not $p.WaitForExit(90000)) { $p.Kill(); "FEHLER Lauf ${lauf}: Zeitlimit" }
    if ([IO.File]::Exists("$Out\log$lauf.txt")) { [IO.File]::ReadAllLines("$Out\log$lauf.txt") } else { "FEHLER Lauf ${lauf}: kein Protokoll" }
  }
} finally {
  $env:POSHNEXT_DATA = $null; $env:POSHNEXT_LAUF = $null
  if ($was) { if ((Get-FileHash "$real\library.json").Hash -eq $was) { 'OK     Echte Sammlung unveraendert' } else { 'FEHLER Echte Sammlung wurde veraendert' } }
}
