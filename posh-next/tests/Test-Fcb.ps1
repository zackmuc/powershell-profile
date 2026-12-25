# Testet die Bayern-Anzeige: Texte fuer alle Spielphasen und ein nachgestelltes Spiel in einer echten Konsole.
# Eigener Datenordner und eigener kleiner Spieldienst, der echte Dienst wird nicht abgefragt.
param([string]$Out = "$env:TEMP\posh-next-fcb")
$data = "$Out\daten"; if ([IO.Directory]::Exists($data)) { [IO.Directory]::Delete($data, $true) }; [void][IO.Directory]::CreateDirectory($data)
$root = [IO.Path]::GetFullPath("$PSScriptRoot\.."); $env:POSHNEXT_DATA = $data
function Check([string]$n, [bool]$ok, $info = '') { $(if ($ok) { 'OK     ' } else { 'FEHLER ' }) + $n + $(if ("$info") { "  [$info]" }) }
$team = { param($side, $id, $name, $k, $s, $p) $t = @{ homeAway = $side; team = @{ id = $id; shortDisplayName = $name; abbreviation = $k }; score = $s }; if ($p) { $t.shootoutScore = $p }; $t }
$plan = { param([object[]]$g) @{ events = @($g | ForEach-Object { @{ id = $_.Id; date = $_.Start.ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm'Z'"); timeValid = $_.Ok -ne $false; league = @{ slug = $_.Liga; name = 'English Name' }; competitions = @(@{ status = @{ type = @{ state = 'pre' } }; competitors = @((& $team 'home' '132' 'Bayern' 'MUN'), (& $team 'away' '131' 'Leverkusen' 'B04')) }) } }) } | ConvertTo-Json -Depth 9 }
$live = { param($id, $state, $name, $clock, $h, $a, $ph, $pa) @{ id = $id; status = @{ displayClock = $clock; type = @{ state = $state; name = $name } }; competitions = @(@{ competitors = @((& $team 'home' '132' 'Bayern' 'MUN' $h $ph), (& $team 'away' '131' 'Leverkusen' 'B04' $a $pa)) }) } | ConvertTo-Json -Depth 9 }

'--- Texte'
$global:PoshNext = @{ Data = $data; Root = $root; Fcb = $true }; . "$root\Fcb.ps1"
$k = [DateTimeOffset]::new([DateTime]'2027-01-16T18:30:00')
$d = Read-FcbPlan (& $plan @(@{ Id = '1'; Start = $k; Liga = 'ger.1' }, @{ Id = '2'; Start = $k.AddDays(4); Liga = 'uefa.champions' }, @{ Id = '3'; Start = $k.AddDays(42); Liga = 'ger.1'; Ok = $false })) $null $k.AddDays(-9)
$v = { param($min, $x = $d, $s = $false) (Get-FcbView $x $k.AddMinutes($min) $s).Text }
$is = { param($n, $got, $want) Check $n ($got -ceq $want) $got }
& $is 'Tage vorher' (& $v (-3 * 1440)) 'Sa 16.01. 18:30  Bayern – Leverkusen  Bundesliga'
& $is 'Schmales Fenster' (& $v (-3 * 1440) $d $true) 'Sa 16.01. 18:30  FCB – B04'
& $is 'Am Vortag' (& $v -1440) 'Morgen 18:30  Bayern – Leverkusen  Bundesliga'
& $is 'Am Spieltag' (& $v -300) 'Heute 18:30  Bayern – Leverkusen  Bundesliga'
& $is 'Letzte Stunde' (& $v -25) 'in 25 Min  Bayern – Leverkusen  Bundesliga'
& $is 'Angepfiffen, noch keine Daten' (& $v 1) 'Anpfiff  Bayern – Leverkusen  Bundesliga'
$l = { param($min, $state, $name, $clock, $h, $a, $ph, $pa) Read-FcbLive (& $live '1' $state $name $clock $h $a $ph $pa) $d $k.AddMinutes($min) }
& $is 'Erste Halbzeit' (& $v 23 (& $l 23 'in' 'STATUS_FIRST_HALF' "23'" 1 0)) "LIVE 23'  Bayern 1:0 Leverkusen"
& $is 'Nachspielzeit' (& $v 47 (& $l 47 'in' 'STATUS_FIRST_HALF' "45'+2'" 1 1)) "LIVE 45'+2'  Bayern 1:1 Leverkusen"
& $is 'Halbzeit' (& $v 50 (& $l 50 'in' 'STATUS_HALFTIME' "45'" 1 1)) 'LIVE Halbzeit  Bayern 1:1 Leverkusen'
Check 'Verbindung weg: Stand mit Uhrzeit' ((& $v 60 (& $l 50 'in' 'STATUS_SECOND_HALF' "50'" 1 1)) -match '\(Stand 19:20\)$') (& $v 60 (& $l 50 'in' 'STATUS_SECOND_HALF' "50'" 1 1))
& $is 'Ende' (& $v 120 (& $l 120 'post' 'STATUS_FULL_TIME' "90'" 2 1)) 'Ende  Bayern 2:1 Leverkusen'
& $is 'Ende nach Verlaengerung' (& $v 150 (& $l 150 'post' 'STATUS_FINAL_AET' "120'" 2 1)) 'Ende  Bayern 2:1 Leverkusen n.V.'
& $is 'Ende nach Elfmeterschiessen' (& $v 160 (& $l 160 'post' 'STATUS_FINAL_PEN' "120'" 2 2 5 4)) 'Ende  Bayern 2:2 Leverkusen  i.E. 5:4'
& $is 'Am naechsten Tag wieder das naechste Spiel' (& $v (15 * 60) (& $l 120 'post' 'STATUS_FULL_TIME' "90'" 2 1)) 'Mi 20.01. 18:30  Bayern – Leverkusen  Champions League'
$verlegt = & $l 5 'post' 'STATUS_POSTPONED' "0'" 0 0
Check 'Verlegtes Spiel faellt weg, Spielplan wird neu geholt' ($verlegt.Games.Count -eq 2 -and (Get-FcbJob $verlegt $k.AddMinutes(5)).Kind -eq 'plan')
& $is 'Uhrzeit noch offen' (& $v (39 * 1440)) 'Sa 27.02.  Bayern – Leverkusen  Bundesliga'
Check 'Kein Spiel mehr: leer' ((& $v (90 * 1440)) -eq '')
$j = { param($min, $x = $d) $x.Plan = $k.AddMinutes($min).ToString('o'); (Get-FcbJob $x $k.AddMinutes($min)).Kind }
Check 'Vor dem Spiel keine Live-Abfrage' (-not (& $j -10)); Check 'Ab Anpfiff Live-Abfrage' ((& $j 1) -eq 'live'); Check 'Nach dem Ende keine mehr' (-not (& $j 121 (& $l 120 'post' 'STATUS_FULL_TIME' "90'" 2 1)))
Check 'Laufendes Spiel bleibt, wenn es im Spielplan schon fehlt' (@((Read-FcbPlan (& $plan @(@{ Id = '2'; Start = $k.AddDays(4); Liga = 'ger.1' })) $d $k.AddMinutes(30)).Games.Id) -contains '1')

'--- Nachgestelltes Spiel in echter Konsole'
Get-EventSubscriber | Where-Object SourceIdentifier -eq 'PowerShell.OnIdle' | Unregister-Event
[IO.File]::Copy("$root\themes\fcb-live.omp.json", "$data\fcb.omp.json", $true)
[IO.File]::WriteAllText("$data\active.json", (@{ Name = 'fcb-live'; Url = 'x'; File = "$data\fcb.omp.json" } | ConvertTo-Json))
$port = 47831; $web = [Net.HttpListener]::new(); $web.Prefixes.Add("http://localhost:$port/"); $web.Start(); $env:POSHNEXT_FCB_URL = "http://localhost:$port"
$code = @"
. '$root\profile-next.ps1'
`$global:t0 = [Diagnostics.Stopwatch]::StartNew(); `$global:last = ''; `$global:typed = 0
`$null = Register-EngineEvent PowerShell.OnIdle -Action { try {
  if (-not `$global:Fcb) { return }; `$Fcb.Takt = 1.5
  if (`$Fcb.Shown -ne `$last) { `$global:last = `$Fcb.Shown; [IO.File]::AppendAllText('$data\log.txt', "ANZEIGE `$(`$Fcb.Shown)``n") }
  # Waehrend 1:0 steht etwas in der Eingabe: es darf nicht verschwinden und nichts neu gezeichnet werden
  if (`$typed -eq 0 -and `$Fcb.Shown -match '1:0') { [Microsoft.PowerShell.PSConsoleReadLine]::Insert('git sta'); `$global:typed = 1; `$global:tt = `$t0.Elapsed.TotalSeconds }
  if (`$Fcb.Shown -match '^Ende' -and `$t0.Elapsed.TotalSeconds -gt 8) {
    `$ui = `$Host.UI.RawUI; `$w = `$ui.WindowSize.Width; `$buf = `$ui.GetBufferContents([Management.Automation.Host.Rectangle]::new(0, 0, `$w - 1, [Console]::CursorTop + 1))
    `$scr = (0..(`$buf.GetLength(0) - 1) | ForEach-Object { `$r = `$_; '[' + (-join (0..(`$w - 1) | ForEach-Object { `$buf[`$r, `$_].Character })).TrimEnd() }) -join [char]10
    `$merk = @([IO.Directory]::GetFiles('$data', 'prompt-*.txt') | ForEach-Object { [IO.File]::ReadAllText(`$_) }) -join ''
    [IO.File]::AppendAllText('$data\log.txt', "START `$(`$PoshNext.FirstPromptMs) / `$(`$PoshNext.ReadyMs) ms``nMERKPROMPT-MIT-STAND `$(`$merk -match 'Leverkusen')``nPWSH-KINDER `$(@(Get-CimInstance Win32_Process -Filter "ParentProcessId=`$PID" | Where-Object Name -match 'pwsh|powershell').Count)``nFEHLER-TEXT [`$(`$Fcb.Error)`$(`$PoshNext.Error)]``nBILDSCHIRM``n`$scr``n")
    [Environment]::Exit(0)
  } } catch { [IO.File]::AppendAllText('$data\log.txt', "ABBRUCH `$_``n"); [Environment]::Exit(1) } }
# Solange etwas in der Eingabe steht, gibt es keinen Leerlauf. Ein Zeitgeber prueft und leert sie nach 5 Sekunden.
`$global:clock = [Timers.Timer]::new(500); `$null = Register-ObjectEvent `$clock Elapsed -Action {
  if (`$typed -ne 1 -or `$t0.Elapsed.TotalSeconds - `$tt -lt 5) { return }
  `$l = ''; `$p = 0; [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]`$l, [ref]`$p); `$global:typed = 2
  [IO.File]::AppendAllText('$data\log.txt', "EINGABE [`$l] Anzeige noch [`$(`$Fcb.Shown)]``n"); [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
}; `$clock.Start()
"@
$q = Start-Process pwsh -PassThru -WindowStyle Minimized -WorkingDirectory $HOME -ArgumentList '-NoLogo', '-NoProfile', '-NoExit', '-EncodedCommand', ([Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($code)))
$sw = [Diagnostics.Stopwatch]::StartNew(); $n = 0; $plans = 0; $ctx = $web.GetContextAsync(); $start = [DateTimeOffset]::Now.AddMinutes(-2)
try {
  while (-not $q.HasExited -and $sw.Elapsed.TotalSeconds -lt 40) {
    if (-not $ctx.Wait(100)) { continue }
    $c = $ctx.Result; $ctx = $web.GetContextAsync()
    if ($c.Request.RawUrl -match 'schedule') { $plans++; $txt = & $plan @(@{ Id = '1'; Start = $start; Liga = 'ger.1' }, @{ Id = '2'; Start = $start.AddDays(4); Liga = 'ger.1' }) }
    else { $n++; $txt = if ($n -le 2) { & $live '1' 'in' 'STATUS_FIRST_HALF' "2'" 0 0 } elseif ($n -le 4) { & $live '1' 'in' 'STATUS_FIRST_HALF' "30'" 1 0 } elseif ($n -le 6) { & $live '1' 'in' 'STATUS_SECOND_HALF' "70'" 1 1 } else { & $live '1' 'post' 'STATUS_FULL_TIME' "90'" 2 1 } }
    $b = [Text.Encoding]::UTF8.GetBytes($txt); $c.Response.OutputStream.Write($b, 0, $b.Length); $c.Response.Close()
  }
} finally { if (-not $q.HasExited) { $q.Kill(); 'FEHLER Zeitlimit' }; $web.Close(); $env:POSHNEXT_DATA = $null; $env:POSHNEXT_FCB_URL = $null }
$log = if ([IO.File]::Exists("$data\log.txt")) { [IO.File]::ReadAllText("$data\log.txt") } else { '' }
Check 'Anzeige 0:0' ($log -match "ANZEIGE LIVE 2'  Bayern 0:0"); Check 'Tor erscheint von selbst' ($log -match "ANZEIGE LIVE 30'  Bayern 1:0")
Check 'Angefangene Eingabe bleibt stehen' ($log -match 'EINGABE \[git sta\] Anzeige noch \[LIVE 30')
Check 'Endstand erscheint von selbst' ($log -match 'ANZEIGE Ende  Bayern 2:1'); Check 'Spielplan nur einmal geholt' ($plans -eq 1) $plans; Check 'Nach Abpfiff keine Abfrage mehr' ($n -eq 7) $n
Check 'Kein alter Stand im gemerkten Prompt' ($log -match 'MERKPROMPT-MIT-STAND False'); Check 'Keine zweite PowerShell' ($log -match 'PWSH-KINDER 0'); Check 'Keine Fehler' ($log -match 'FEHLER-TEXT \[\]')
$log
