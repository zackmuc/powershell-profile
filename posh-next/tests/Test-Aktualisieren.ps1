# Testet "Themes aktualisieren": erst die Regeln mit nachgestellten Downloads, dann ueber die Oberflaeche
# mit echtem Netz. Eigener Datenordner, die echte Sammlung bleibt unberuehrt.
param([string]$Out = "$env:TEMP\posh-next-neu")
$real = "$HOME\.posh-next"; $data = "$Out\daten"
if ([IO.Directory]::Exists($Out)) { [IO.Directory]::Delete($Out, $true) }
foreach ($d in 'themes', 'previews') { [void][IO.Directory]::CreateDirectory("$data\$d") }
$was = if ([IO.File]::Exists("$real\library.json")) { (Get-FileHash "$real\library.json").Hash }
$env:POSHNEXT_DATA = $data; $env:POSHNEXT_MASK = $null
function Check([string]$n, [bool]$ok, $info = '') { $(if ($ok) { 'OK     ' } else { 'FEHLER ' }) + $n + $(if ("$info") { "  [$info]" }) }
try {
  # ---- Regeln, ohne Netz
  & {
    . "$PSScriptRoot\..\ThemeLib.ps1"
    $plain = '{ "blocks": [ { "segments": [ { "type": "path" } ] } ] }'
    $other = '{ "blocks": [ { "segments": [ { "type": "git" } ] } ] }'
    $cmd = '{ "blocks": [ { "segments": [ { "type": "command", "properties": { "command": "whoami" } } ] } ] }'
    $ext = '{"extends":"https://example.invalid/x.omp.json","blocks":[]}'
    $script:answer = $null
    function Get-ThemeText([string]$Url) { if ($script:answer -eq 'aus') { throw '404' }; $script:answer }
    $t = [pscustomobject]@{ Id = 'abc'; Url = 'https://example.invalid/a.omp.json' }
    $file = "$ThemeDir\abc.omp.json"
    $run = {
      param($have, $get)
      if ($null -eq $have) { [IO.File]::Delete($file) } else { [IO.File]::WriteAllText($file, $have) }
      foreach ($n in 'abc.svg', 'abc.card.png', 'abc.card.json') { [IO.File]::WriteAllText("$PreviewDir\$n", 'x') }
      $script:answer = $get; Update-ThemeFile $t
    }
    $now = { [IO.File]::ReadAllText($file) }
    $r = & $run $plain $plain; Check 'Unveraendert: Datei bleibt, Vorschau wird neu gezeichnet' ($r.State -eq 'gleich' -and $r.Redraw -and -not [IO.File]::Exists("$PreviewDir\abc.svg") -and -not [IO.File]::Exists("$PreviewDir\abc.card.json")) $r.State
    $r = & $run $plain $other; Check 'Geaendert: neue Fassung uebernommen' ($r.State -eq 'geaendert' -and (& $now) -eq $other) $r.State
    $r = & $run $plain 'aus'; Check 'Nicht erreichbar: bisherige Fassung bleibt' ($r.State -eq 'fehlt' -and (& $now) -eq $plain) $r.State
    $r = & $run $plain 'Seite nicht gefunden'; Check 'Antwort ist kein Theme: bisherige Fassung bleibt' ($r.State -eq 'fehlt' -and (& $now) -eq $plain) $r.State
    $r = & $run $plain $cmd; Check 'Neu mit Befehl: wird nicht uebernommen' ($r.State -eq 'befehle' -and (& $now) -eq $plain) $r.State
    $r = & $run $plain $ext; Check 'Neu mit extends: wird nicht uebernommen' ($r.State -eq 'befehle' -and (& $now) -eq $plain) $r.State
    $r = & $run $cmd $cmd; Check 'Theme mit Befehl: Bild bleibt, nichts wird ausgefuehrt' ($r.State -eq 'gleich' -and -not $r.Redraw -and [IO.File]::Exists("$PreviewDir\abc.svg")) $r.State
    $r = & $run $null $plain; Check 'Noch nie geladen: wird geholt' ($r.State -eq 'neu' -and (& $now) -eq $plain) $r.State
    $t = [pscustomobject]@{ Id = 'abc'; Url = 'https://github.com/x/y/discussions/1#theme-1.omp.json' }
    $r = & $run $plain 'aus'; Check 'Code aus Diskussionen wird nicht als Datei geladen' ($r.State -eq 'gleich' -and (& $now) -eq $plain) $r.State
  }

  # ---- Oberflaeche, mit Netz
  [IO.Directory]::Delete($data, $true); foreach ($d in 'themes', 'previews') { [void][IO.Directory]::CreateDirectory("$data\$d") }
  foreach ($d in 'themes', 'previews') { if ([IO.Directory]::Exists("$real\$d")) { Copy-Item "$real\$d\*" "$data\$d" -Exclude '*.card.*' } }
  Copy-Item "$real\library.json" $data; if ([IO.File]::Exists("$real\active.json")) { Copy-Item "$real\active.json" $data }
  $lib = [IO.File]::ReadAllText("$data\library.json") | ConvertFrom-Json
  # Ohne die Hunderte Themes von Themen-Seiten, sonst sprengt das Laden aus dem Netz das Zeitlimit
  $topic = @($lib.Sources | Where-Object Kind -eq 'Themenseite' | ForEach-Object Id)
  $lib.Sources = @($lib.Sources | Where-Object Kind -ne 'Themenseite'); $lib.Themes = @($lib.Themes | Where-Object { @($_.Src | Where-Object { $_ -notin $topic }).Count })
  foreach ($x in $lib.Themes) { $x.Src = @($x.Src | Where-Object { $_ -notin $topic }) }
  # Ein Theme, das es im Netz nicht gibt, mit vorhandener Datei: muss so bleiben
  $lib.Themes = @($lib.Themes) + [pscustomobject]@{ Id = 'feedfacefeedface'; Name = 'gibtsnicht'; Url = 'https://raw.githubusercontent.com/zackmuc/powershell-profile/posh-next/gibt-es-nicht.omp.json'; Author = 'test'; Src = @('mine'); Fav = $false; Removed = $false }
  [IO.File]::WriteAllText("$data\library.json", ($lib | ConvertTo-Json -Depth 5))
  [IO.File]::WriteAllText("$data\themes\feedfacefeedface.omp.json", '{ "blocks": [ { "type": "prompt", "segments": [ { "type": "path", "style": "plain", "template": "alt " } ] } ] }')
  # Ein offizielles Theme lokal veraendern: muss wieder auf den Stand im Netz kommen
  $v = $lib.Themes | Where-Object { $_.Url -match 'JanDeDobbeleer/oh-my-posh/.+/agnoster\.omp\.json' } | Select-Object -First 1
  [IO.File]::WriteAllText("$data\themes\$($v.Id).omp.json", '{ "blocks": [ { "type": "prompt", "segments": [ { "type": "path", "style": "plain", "template": "veraltet " } ] } ] }')
  [IO.File]::Delete("$data\previews\$($v.Id).svg")
  [IO.File]::WriteAllText("$Out\ziel.txt", $v.Id)
  [IO.File]::WriteAllText("$data\language.txt", 'de')
  $p = Start-Process pwsh -PassThru -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', "`"$PSScriptRoot\..\ThemeManager.ps1`"", '-Shot', "`"$Out`"", '-ShotScript', 'tests\Aktualisieren-Ablauf.ps1'
  if (-not $p.WaitForExit(240000)) { $p.Kill(); 'FEHLER Zeitlimit' }
  if ([IO.File]::Exists("$Out\log.txt")) { [IO.File]::ReadAllLines("$Out\log.txt") } else { 'FEHLER kein Protokoll' }
} finally {
  $env:POSHNEXT_DATA = $null
  if ($was) { Check 'Echte Sammlung unveraendert' ((Get-FileHash "$real\library.json").Hash -eq $was) }
}
