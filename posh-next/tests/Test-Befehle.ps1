# Testet die Rueckfrage bei Themes mit Befehlen in einem eigenen Datenordner. Es wird nichts ausgefuehrt:
# "Im Terminal testen" startet hier kein Fenster. Die echte Sammlung bleibt unberuehrt.
param([string]$Out = "$env:TEMP\posh-next-befehle")
$real = "$HOME\.posh-next"; $data = "$Out\daten"
if ([IO.Directory]::Exists($Out)) { [IO.Directory]::Delete($Out, $true) }
foreach ($d in 'themes', 'previews') { [void][IO.Directory]::CreateDirectory("$data\$d") }
$was = if ([IO.File]::Exists("$real\library.json")) { (Get-FileHash "$real\library.json").Hash }
foreach ($d in 'themes', 'previews') { if ([IO.Directory]::Exists("$real\$d")) { Copy-Item "$real\$d\*" "$data\$d" -Exclude '*.card.*' } }
Copy-Item "$real\library.json" $data
$lib = [IO.File]::ReadAllText("$data\library.json") | ConvertFrom-Json
# Ein Theme mit harmlosem Befehl aus einer fremden Quelle
$src = @($lib.Sources | Where-Object { $_.Url })[0].Id
$lib.Themes = @($lib.Themes) + [pscustomobject]@{ Id = 'c0ffeec0ffeec0ff'; Name = 'mitbefehl'; Url = 'https://example.invalid/mitbefehl.omp.json'; Author = 'test'; Src = @($src); Fav = $false; Removed = $false }
[IO.File]::WriteAllText("$data\library.json", ($lib | ConvertTo-Json -Depth 5))
[IO.File]::WriteAllText("$data\themes\c0ffeec0ffeec0ff.omp.json", '{ "blocks": [ { "type": "prompt", "segments": [ { "type": "command", "style": "plain", "properties": { "shell": "cmd", "command": "echo hallo" } } ] } ] }')
[IO.File]::WriteAllText("$data\language.txt", 'de')
$env:POSHNEXT_DATA = $data; $env:POSHNEXT_MASK = '1'
try {
  # ---- Erkennung, auch bei verschleierter Schreibweise
  & {
    . "$PSScriptRoot\..\ThemeLib.ps1"
    $ja = @('{"type":"command","command":"calc"}', '{"type":"comm\u0061nd","properties":{"comm\u0061nd":"calc"}}', '{"t\u0079pe":"command","options":{"script":"calc"}}', '{"type":"command","shell":"calc"}', '{"blocks":[{"segments":[{"type":"command","properties":{"command":"calc"}}]}]}', '{"type":"command"', "type: !!str command", "- &x command`n  type: *x", "type: >-`n  command", 'type: "\x63ommand"', "type = '''command'''", 'type = """command"""')
    $nein = @('{"type":"git","template":"\uf1d3 {{ .HEAD }}"}', '{"type":"text","template":"\ud83d\ude00 command"}', "type: path`nstyle: powerline", 'type = "status"', '{"tooltips":[{"type":"command","template":"{{ .Tip }}","tips":["Note: Tab helps"]}]}', '{"type":"command"}')
    # Aufrufe in Vorlagen, Adressen mit Platzhaltern, nachgeladene Configs
    $ja += @('{"template":"{{ cmd \"calc\" }}"}', '{"template":"{{ \u0063md \"calc\" }}"}', '{"template":"{{\ncmd \"calc\"}}"}', '{"template":"{{ \"calc\" | cmd }}"}', 'template = "{{ cmd \"calc\" }}"', '{"template":"{{ readFile \"x\" }}"}', '{"type":"http","options":{"url":"https://x.invalid/?k={{ .Env.TOKEN }}"}}', '{"extends":"https://x.invalid/a.json"}')
    $nein += @('{"extends": "", "final_space": true}', '{"mapped_shell_names":{"cmd":"CMD"}}', '{"template":"{{ if glob \".git\" }}x{{ end }}"}', '{"url":"https://wakatime.com/api/v1?api_key={{ .Env.KEY }}"}')
    $miss = @($ja | Where-Object { -not (Test-ThemeCommands $_) }); $false_ = @($nein | Where-Object { Test-ThemeCommands $_ })
    if ($miss.Count) { "FEHLER Befehl nicht erkannt: $($miss -join ' | ')" } else { "OK     Alle $($ja.Count) Schreibweisen eines Befehls werden erkannt" }
    if ($false_.Count) { "FEHLER Harmloses als Befehl erkannt: $($false_ -join ' | ')" } else { 'OK     Normale Themes werden nicht als Befehl erkannt' }
    # Die Anzeige muss das ganze Skript zeigen, auch mehrzeilig in YAML und TOML
    $yaml = "blocks:`n  - segments:`n      - type: command`n        properties:`n          shell: bash`n          script: |`n            one`n`n            curl -s wttr.in`n            fi`n            fi`n        style: plain`nfinal_space: true"
    $toml = "[[blocks.segments]]`ntype = 'command'`n[blocks.segments.properties]`nscript = '''`ncurl -s wttr.in`necho ende`n'''`n"
    $y = Get-ThemeCommandText $yaml; $m = Get-ThemeCommandText $toml; $j = Get-ThemeCommandText ('{"template":"{{ cmd \"calc\" }} ' + ('x' * 200) + ' ENDE"}')
    if ($y -match 'script: \|' -and $y -match 'curl -s wttr\.in' -and @($y -split "`n" | Where-Object { $_.Trim() -eq 'fi' }).Count -eq 2 -and $y -notmatch 'style: plain|final_space') { 'OK     YAML-Skript wird vollstaendig angezeigt' } else { "FEHLER YAML-Skript: $y" }
    if ($m -match 'curl -s wttr\.in' -and $m -match 'echo ende') { 'OK     TOML-Skript wird vollstaendig angezeigt' } else { "FEHLER TOML-Skript: $m" }
    if ($j -match 'ENDE') { 'OK     Lange Vorlage wird nicht abgeschnitten' } else { "FEHLER Vorlage abgeschnitten: $j" }
    $a = Get-ThemeCommandText "- type: command`n  properties:`n    command: cmd`n    args:`n    - /c`n    - calc LISTE`n  style: plain"
    if ($a -match 'calc LISTE' -and $a -notmatch 'style: plain') { 'OK     Argumentliste wird mit angezeigt' } else { "FEHLER Argumentliste: $a" }
    $q = Get-ThemeCommandText "- type: command`n  script: `"echo a;`n    echo ZWEITE`"`n  style: plain"
    if ($q -match 'ZWEITE') { 'OK     Umgebrochener Befehl wird ganz angezeigt' } else { "FEHLER Umbruch: $q" }
    $v = Get-ThemeCommandText "x: &s |`n  calc VERWEIS`nb:`n  type: command`n  script: *s"
    if ($v -match 'calc VERWEIS') { 'OK     Verweise: ganze Datei wird angezeigt' } else { "FEHLER Verweis: $v" }
    $o = Get-ThemeCommandText '{"tooltips":[{"type":"command","template":"{{ .Tip }}","tips":["EINTIPP"]}]}'
    $p = Get-ThemeCommandText "- type: command`n  style: plain"
    if ($o -match 'ohne Befehl|no command' -and $o -match 'EINTIPP' -and $p -match 'keinen Befehl|no command') { 'OK     Segment ohne Befehl wird als solches erklaert' } else { "FEHLER Segment ohne Befehl: $o / $p" }
    $leer = @($ja | Where-Object { -not (Get-ThemeCommandText $_) })
    if ($leer.Count) { "FEHLER Rueckfrage ohne Inhalt: $($leer -join ' | ')" } else { 'OK     Zu jeder erkannten Schreibweise steht etwas in der Rueckfrage' }
  }
  $p = Start-Process pwsh -PassThru -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', "`"$PSScriptRoot\..\ThemeManager.ps1`"", '-Shot', "`"$Out`"", '-Mode', 'Dark', '-ShotScript', 'tests\Befehle-Ablauf.ps1'
  if (-not $p.WaitForExit(150000)) { $p.Kill(); 'FEHLER Zeitlimit' }
  if ([IO.File]::Exists("$Out\log.txt")) { [IO.File]::ReadAllLines("$Out\log.txt") } else { 'FEHLER kein Protokoll' }
} finally {
  $env:POSHNEXT_DATA = $null; $env:POSHNEXT_MASK = $null
  if ($was) { if ((Get-FileHash "$real\library.json").Hash -eq $was) { 'OK     Echte Sammlung unveraendert' } else { 'FEHLER Echte Sammlung wurde veraendert' } }
}
