# Fcb.ps1 - naechstes Spiel und Live-Spielstand des FC Bayern fuer den Prompt.
# Wird von profile-next.ps1 nur geladen, wenn das aktive Theme POSH_FCB benutzt.
# Geht auch ohne posh-next: im eigenen Profil nach oh-my-posh laden:   . "C:\Pfad\Fcb.ps1"
#
# Ergebnis steht in zwei Umgebungsvariablen, die das Theme anzeigt:
#   POSH_FCB       Text, z. B. "Heute 18:30  Gladbach – Bayern  Bundesliga"
#   POSH_FCB_MODE  next (kommt), live (laeuft), done (beendet) oder leer
#
# Abgerufen wird ohne zu warten: Anfrage starten, Eingabe bleibt frei, Antwort beim naechsten Leerlauf lesen.
#   Spielplan alle 6 Stunden, Spielstand nur waehrend eines Spiels alle 30 Sekunden.
#   Mehrere Konsolen teilen sich ~\.posh-next\fcb.json, es fragt immer nur eine.

$fcbAllein = -not $global:PoshNext
if ($fcbAllein) { $global:PoshNext = @{ Data = "$HOME\.posh-next"; Fcb = $true }; [void][IO.Directory]::CreateDirectory($PoshNext.Data) }
$global:Fcb = @{
  Team = '132'; Base = $(if ($env:POSHNEXT_FCB_URL) { $env:POSHNEXT_FCB_URL } else { 'https://site.api.espn.com/apis/site/v2/sports/soccer' })
  File = "$($PoshNext.Data)\fcb.json"; Stamp = [DateTime]::MinValue; Data = $null
  Http = $null; Task = $null; Kind = ''; Next = [DateTime]::MinValue; Text = ''; Mode = ''; Shown = ''; Hide = $false; Takt = 30; Error = ''
}
$global:FcbLiga = @{ 'ger.1' = 'Bundesliga'; 'ger.dfb_pokal' = 'DFB-Pokal'; 'uefa.champions' = 'Champions League'; 'club.friendly' = 'Testspiel'; 'ger.super_cup' = 'Supercup'; 'uefa.super_cup' = 'Supercup'; 'fifa.cwc' = 'Klub-WM' }

function global:ConvertTo-FcbTime($s) { [DateTimeOffset]::Parse($s, [Globalization.CultureInfo]::InvariantCulture, 'AssumeUniversal') }

# ---------------------------------------------------------------- Antworten lesen
function global:Read-FcbPlan([string]$Json, $Old, [DateTimeOffset]$Now) {
  $games = @(foreach ($e in ($Json | ConvertFrom-Json -DateKind String).events) {
      $c = $e.competitions[0]; if ($c.status.type.state -eq 'post') { continue }
      $h = @($c.competitors | Where-Object homeAway -eq 'home')[0].team; $a = @($c.competitors | Where-Object homeAway -eq 'away')[0].team
      if (-not $h -or -not $a) { continue }
      @{ Id = "$($e.id)"; Liga = "$($e.league.slug)"; LigaName = "$($e.league.name)"; Start = (ConvertTo-FcbTime $e.date).ToString('o'); TimeOk = $e.timeValid -ne $false
        Home = $h.shortDisplayName; Away = $a.shortDisplayName; HomeK = $(if ($h.id -eq $Fcb.Team) { 'FCB' } else { $h.abbreviation }); AwayK = $(if ($a.id -eq $Fcb.Team) { 'FCB' } else { $a.abbreviation }) }
    })
  # Ein laufendes Spiel behalten, falls es im Spielplan schon fehlt
  $ids = @($games.Id)
  $games += @($Old.Games | Where-Object { $_ -and $_.Id -notin $ids -and (ConvertTo-FcbTime $_.Start) -le $Now -and (ConvertTo-FcbTime $_.Start).AddHours(6) -gt $Now })
  @{ Plan = $Now.ToString('o'); Games = @($games | Sort-Object { ConvertTo-FcbTime $_.Start }); Live = $Old.Live }
}
function global:Read-FcbLive([string]$Json, $Old, [DateTimeOffset]$Now) {
  $e = $Json | ConvertFrom-Json -DateKind String; $c = $e.competitions[0]; $st = if ($e.status) { $e.status } else { $c.status }
  $h = @($c.competitors | Where-Object homeAway -eq 'home')[0]; $a = @($c.competitors | Where-Object homeAway -eq 'away')[0]; $id = "$($e.id)"
  if ($st.type.name -match 'POSTPONED|CANCEL') {
    # Verlegt oder abgesagt: Spiel streichen und den Spielplan neu holen
    return @{ Plan = [DateTimeOffset]::MinValue.ToString('o'); Games = @($Old.Games | Where-Object Id -ne $id); Live = $null }
  }
  @{ Plan = $Old.Plan; Games = @($Old.Games)
    Live = @{ Id = $id; State = "$($st.type.state)"; Status = "$($st.type.name)"; Clock = "$($st.displayClock)"; HS = "$($h.score)"; AS = "$($a.score)"; HP = "$($h.shootoutScore)"; AP = "$($a.shootoutScore)"; Checked = $Now.ToString('o') } }
}

# ---------------------------------------------------------------- Was gilt gerade?
# Laufendes oder gerade beendetes Spiel, sonst das naechste
function global:Get-FcbGame($Data, [DateTimeOffset]$Now) {
  foreach ($g in $Data.Games) {
    $s = ConvertTo-FcbTime $g.Start; $l = if ($Data.Live.Id -eq $g.Id) { $Data.Live }
    if ($l.State -eq 'post') { if ($s.AddHours(14) -gt $Now) { return $g } else { continue } }   # Ergebnis bis 14 Stunden nach Anpfiff
    if ($s.AddHours($(if ($l.State -eq 'in') { 6 } else { 4 })) -gt $Now) { return $g }
  }
}
function global:Get-FcbView($Data, [DateTimeOffset]$Now, [bool]$Short) {
  $g = Get-FcbGame $Data $Now; if (-not $g) { return @{ Mode = ''; Text = '' } }
  $l = if ($Data.Live.Id -eq $g.Id) { $Data.Live }; $start = (ConvertTo-FcbTime $g.Start).ToLocalTime(); $loc = $Now.ToLocalTime()
  $h = if ($Short) { $g.HomeK } else { $g.Home }; $a = if ($Short) { $g.AwayK } else { $g.Away }; $de = [Globalization.CultureInfo]::GetCultureInfo('de-DE')
  if ($l.State -in 'in', 'post') {
    $score = "$h $($l.HS):$($l.AS) $a"
    if ($l.HP -and $l.AP) { $score += "  i.E. $($l.HP):$($l.AP)" } elseif ($l.Status -match 'AET') { $score += ' n.V.' }
    if ($l.State -eq 'post') { return @{ Mode = 'done'; Text = "Ende  $score" } }
    $clock = if ($l.Status -match 'HALFTIME') { 'Halbzeit' } elseif ($l.Status -match 'SHOOTOUT|PENALT') { 'Elfmeter' } elseif ($l.Status -match 'SUSPENDED|DELAY|ABANDON') { 'Unterbrochen' } else { $l.Clock }
    $old = ConvertTo-FcbTime $l.Checked
    if ($Now - $old -gt [TimeSpan]::FromMinutes(5)) { $score += "  (Stand $($old.ToLocalTime().ToString('HH:mm')))" }   # keine Verbindung: nicht als aktuell ausgeben
    return @{ Mode = 'live'; Text = "LIVE $clock  $score" }
  }
  $left = $start - $loc; $days = ($start.Date - $loc.Date).Days
  $when = if ($left -le [TimeSpan]::Zero) { 'Anpfiff' }
  elseif ($g.TimeOk -and $left.TotalMinutes -lt 60) { "in $([Math]::Ceiling($left.TotalMinutes)) Min" }
  else { $(if ($days -eq 0) { 'Heute' } elseif ($days -eq 1) { 'Morgen' } else { $start.ToString('ddd dd.MM.', $de) }) + $(if ($g.TimeOk) { $start.ToString(' HH:mm') } else { '' }) }
  $liga = if ($FcbLiga[$g.Liga]) { $FcbLiga[$g.Liga] } else { $g.LigaName }
  @{ Mode = 'next'; Text = "$when  $h – $a" + $(if ($Short) { '' } else { "  $liga" }) }
}
# Was muss abgerufen werden? Leer, wenn alles frisch ist
function global:Get-FcbJob($Data, [DateTimeOffset]$Now) {
  $g = Get-FcbGame $Data $Now
  if ($g) {
    $l = if ($Data.Live.Id -eq $g.Id) { $Data.Live }
    if ($l.State -ne 'post' -and (ConvertTo-FcbTime $g.Start) -le $Now -and (-not $l -or $Now - (ConvertTo-FcbTime $l.Checked) -ge [TimeSpan]::FromSeconds($Fcb.Takt))) { return @{ Kind = 'live'; Wait = $Fcb.Takt * 0.7; Url = "$($Fcb.Base)/$($g.Liga)/scoreboard/$($g.Id)" } }
  }
  if (-not $Data.Plan -or $Now - (ConvertTo-FcbTime $Data.Plan) -ge [TimeSpan]::FromHours(6)) { return @{ Kind = 'plan'; Wait = 600; Url = "$($Fcb.Base)/all/teams/$($Fcb.Team)/schedule?fixture=true&lang=de&region=de" } }
}

# ---------------------------------------------------------------- Ablauf
function global:Update-Fcb {
  try {
    $now = [DateTimeOffset]::UtcNow
    # Fertige Antwort uebernehmen und fuer alle Konsolen speichern
    if ($Fcb.Task -and $Fcb.Task.IsCompleted) {
      $t = $Fcb.Task; $Fcb.Task = $null
      if ($t.IsCompletedSuccessfully) {
        $Fcb.Data = if ($Fcb.Kind -eq 'plan') { Read-FcbPlan $t.Result $Fcb.Data $now } else { Read-FcbLive $t.Result $Fcb.Data $now }
        $tmp = "$($Fcb.File).$PID"; [IO.File]::WriteAllText($tmp, ($Fcb.Data | ConvertTo-Json -Depth 5)); [IO.File]::Move($tmp, $Fcb.File, $true)
        $Fcb.Stamp = [IO.File]::GetLastWriteTimeUtc($Fcb.File); $Fcb.Error = ''
      } else { $Fcb.Error = "$($t.Exception.InnerException.Message)" }
    }
    # Neuere Daten einer anderen Konsole uebernehmen
    $s = [IO.File]::GetLastWriteTimeUtc($Fcb.File)
    if ($s -ne $Fcb.Stamp -and [IO.File]::Exists($Fcb.File)) { $Fcb.Data = [IO.File]::ReadAllText($Fcb.File) | ConvertFrom-Json -DateKind String -AsHashtable; $Fcb.Stamp = $s }
    if (-not $Fcb.Task -and ($job = Get-FcbJob $Fcb.Data $now)) {
      # Merkdatei: verhindert doppelte Anfragen mehrerer Konsolen und staendige Versuche ohne Netz
      $claim = "$($PoshNext.Data)\fcb-$($job.Kind).versuch"
      if ($now.UtcDateTime - [IO.File]::GetLastWriteTimeUtc($claim) -ge [TimeSpan]::FromSeconds($job.Wait)) {
        [IO.File]::WriteAllText($claim, '')
        if (-not $Fcb.Http) { $Fcb.Http = [Net.Http.HttpClient]::new(); $Fcb.Http.Timeout = [TimeSpan]::FromSeconds(10); [void]$Fcb.Http.DefaultRequestHeaders.UserAgent.TryParseAdd('posh-next') }
        $Fcb.Kind = $job.Kind; $Fcb.Task = $Fcb.Http.GetStringAsync($job.Url)
      }
    }
    $v = Get-FcbView $Fcb.Data $now ([Console]::WindowWidth -lt 110); $Fcb.Text = $v.Text; $Fcb.Mode = $v.Mode
  } catch { $Fcb.Error = "$_" }
}
# Vor jedem Prompt: Text an das Theme geben
function global:Set-FcbEnv {
  Update-Fcb; $Fcb.Shown = $Fcb.Text
  $env:POSH_FCB = if ($Fcb.Hide) { '' } else { $Fcb.Text }; $env:POSH_FCB_MODE = $Fcb.Mode
}
# Im Leerlauf: hat sich etwas geaendert und ist nichts eingetippt, zeichnet sich der Prompt neu
function global:Step-Fcb {
  if (-not $PoshNext.Fcb -or [DateTime]::UtcNow -lt $Fcb.Next) { return }
  $Fcb.Next = [DateTime]::UtcNow.AddSeconds(1); Update-Fcb
  if ($Fcb.Text -eq $Fcb.Shown) { return }
  $line = ''; $pos = 0; [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$pos)
  if (-not $line) { [Console]::OutputEncoding = [Text.Encoding]::UTF8; [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt() }
}
$null = Register-EngineEvent -SourceIdentifier PowerShell.OnIdle -Action { try { Step-Fcb } catch { $Fcb.Error = "$_" } }
if ($fcbAllein) { Set-Alias -Name Set-PoshContext -Value Set-FcbEnv -Scope Global -Force }   # oh-my-posh ruft das vor jedem Prompt auf
