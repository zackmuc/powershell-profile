# StartCard.ps1 - Startkarte in drei Varianten (Zeile, Karte, Dashboard)
# Nutzt nur .NET, damit der Start schnell bleibt. Details zu Pfaden zeigt "poshinfo".

function global:Get-PoshCardData {
  $d = @{ Theme = $PoshNext.Name; Colors = @(); Omp = ''; Themes = 0 }
  $dir = "$($PoshNext.Data)\themes"
  # Themes der Sammlung zaehlen, nicht die Dateien im Zwischenspeicher (dort liegen auch entfernte und nur gefundene)
  $lib = "$($PoshNext.Data)\library.json"; if ([IO.File]::Exists($lib)) { $d.Themes = [regex]::Count([IO.File]::ReadAllText($lib), '"Fav":') }
  # Farben des aktiven Themes: aus der lokalen Kopie, nie aus dem Netz
  $f = $PoshNext.File
  if ($f -match '^https?:') { $f = "$dir\" + [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($f)), 0, 8).ToLowerInvariant() + '.omp.json' }
  if ($f -and [IO.File]::Exists($f)) {
    $seen = [Collections.Generic.List[string]]::new()
    foreach ($m in [regex]::Matches([IO.File]::ReadAllText($f), '#[0-9a-fA-F]{6}\b')) { $c = $m.Value.ToLowerInvariant(); if (-not $seen.Contains($c) -and $c -notmatch '^#([012][0-9a-f]){3}$') { $seen.Add($c) }; if ($seen.Count -ge 6) { break } }
    $d.Colors = $seen
  }
  $d.Omp = (Get-PoshInstalled 'JanDeDobbeleer.OhMyPosh') -replace '^(\d+\.\d+\.\d+)\.0$', '$1'
  $drive = [IO.DriveInfo]::new('C'); $d.DiskFree = $drive.AvailableFreeSpace / 1GB; $d.DiskUsed = 1 - $drive.AvailableFreeSpace / $drive.TotalSize
  $g = [GC]::GetGCMemoryInfo(); $d.Ram = if ($g.TotalAvailableMemoryBytes) { $g.MemoryLoadBytes / $g.TotalAvailableMemoryBytes } else { 0 }
  $up = [TimeSpan]::FromMilliseconds([Environment]::TickCount64)
  $d.Up = if ($up.Days) { "$($up.Days) T $($up.Hours) Std" } else { "$($up.Hours) Std $($up.Minutes) Min" }
  $d.Date = [DateTime]::Now.ToString('dddd, d. MMMM', [Globalization.CultureInfo]::GetCultureInfo('de-DE'))
  $d
}

# Paket-Id des Terminals zu einem Programmpfad, sonst leer
function global:ConvertTo-PoshTerminalId([string]$Path) {
  if ($Path -notmatch '\\Microsoft\.(WindowsTerminalCanary|WindowsTerminalPreview|WindowsTerminal|IntelligentTerminal)_[^\\]+\\') { return '' }
  switch ($Matches[1]) { 'WindowsTerminalCanary' { 'Microsoft.WindowsTerminal.Canary' } 'WindowsTerminalPreview' { 'Microsoft.WindowsTerminal.Preview' } default { "Microsoft.$_" } }
}

# In welchem Terminal laeuft DIESE Konsole? Im Zweifel leer, dann gibt es keinen Terminal-Hinweis.
function global:Get-PoshTerminal {
  if ($PoshNext.Terminal) { return $PoshNext.Terminal }
  $id = ''
  # 1. Normalfall: das Terminal hat die Konsole direkt gestartet
  try { $q = [Diagnostics.Process]::GetCurrentProcess().Parent; if ($q.ProcessName -eq 'WindowsTerminal') { $id = ConvertTo-PoshTerminalId $q.MainModule.FileName } } catch {}
  # 2. Sonst: wem gehoert das Fenster dieser Konsole? (z. B. pwsh in pwsh oder per Doppelklick gestartet)
  if (-not $id) {
    try {
      if (-not $PoshNext.Win32) {
        $tb = [Reflection.Emit.AssemblyBuilder]::DefineDynamicAssembly([Reflection.AssemblyName]::new('PoshNextWin32'), 'Run').DefineDynamicModule('m').DefineType('PoshNextWin32', 'Public')
        foreach ($m in @('GetConsoleWindow', 'kernel32.dll', [IntPtr], [type[]]@()), @('GetAncestor', 'user32.dll', [IntPtr], [type[]]@([IntPtr], [uint32])), @('GetWindowThreadProcessId', 'user32.dll', [uint32], [type[]]@([IntPtr], [IntPtr]))) {
          $tb.DefinePInvokeMethod($m[0], $m[1], 'Public, Static, PinvokeImpl', 'Standard', $m[2], $m[3], 'Winapi', 'Unicode').SetImplementationFlags('PreserveSig')
        }
        $PoshNext.Win32 = $tb.CreateType()
      }
      $w = $PoshNext.Win32; $mem = [Runtime.InteropServices.Marshal]::AllocHGlobal(4)
      try { [void]$w::GetWindowThreadProcessId($w::GetAncestor($w::GetConsoleWindow(), 3), $mem); $owner = [Runtime.InteropServices.Marshal]::ReadInt32($mem) } finally { [Runtime.InteropServices.Marshal]::FreeHGlobal($mem) }
      $id = ConvertTo-PoshTerminalId ([Diagnostics.Process]::GetProcessById($owner).MainModule.FileName)
    } catch {}
  }
  $PoshNext.Terminal = $id; $id
}

# Aktive Version eines Store-Pakets aus der Registry (schnell, ohne winget).
# -Staged: neueste schon heruntergeladene Version, die evtl. noch auf einen Neustart des Programms wartet
function global:Get-PoshInstalled([string]$Id, [switch]$Staged) {
  $p = switch ($Id) {
    'Microsoft.PowerShell' { return ("$($PSVersionTable.PSVersion)" -replace '-.*') }
    'JanDeDobbeleer.OhMyPosh' { 'ohmyposh.cli_' } 'Microsoft.WindowsTerminal' { 'Microsoft.WindowsTerminal_' } 'Microsoft.WindowsTerminal.Canary' { 'Microsoft.WindowsTerminalCanary_' }
    'Microsoft.WindowsTerminal.Preview' { 'Microsoft.WindowsTerminalPreview_' } 'Microsoft.IntelligentTerminal' { 'Microsoft.IntelligentTerminal_' }
    default { return '' }
  }
  $max = $null
  try {
    if ($Staged) { $names = [IO.Directory]::GetDirectories('C:\Program Files\WindowsApps', "$p*") | ForEach-Object { [IO.Path]::GetFileName($_) } }
    else {
      if (-not $PoshNext.Packages) { $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages'); $PoshNext.Packages = $k.GetSubKeyNames(); $k.Dispose() }
      $names = $PoshNext.Packages
    }
    foreach ($x in $names) { if ($x.StartsWith($p) -and $x -match '^[^_]+_([\d.]+)_(x64|arm64)_') { $v = [version]$Matches[1]; if ($v -gt $max) { $max = $v } } }
  } catch {}
  "$max"
}
# Offene Updates aus der letzten Pruefung. Schon Erledigtes faellt sofort weg.
function global:Get-PoshUpdates([switch]$Detail) {
  $f = "$($PoshNext.Data)\updates.txt"
  if ($PoshNext.NoUpdates -or -not [IO.File]::Exists($f)) { return }
  foreach ($l in [IO.File]::ReadAllLines($f)) {
    $p = $l.Split("`t"); if ($p.Count -ne 5) { continue }
    # Terminals: nur das, in dem diese Konsole laeuft. Die anderen bleiben aussen vor.
    if ($p[1] -match '^Microsoft\.(WindowsTerminal|IntelligentTerminal)(\.|$)' -and $p[1] -ne (Get-PoshTerminal)) { continue }
    $now = Get-PoshInstalled $p[1]; $own = [bool]$now; if (-not $own) { $now = $p[2] }
    if ($p[1] -eq 'Microsoft.WindowsTerminal.Canary' -and -not $own) { continue }
    $a = $null; $b = $null
    if ($own -and [version]::TryParse($now, [ref]$a) -and [version]::TryParse($p[3], [ref]$b)) {
      $n = { param($v) [version]::new($v.Major, $v.Minor, [Math]::Max(0, $v.Build), [Math]::Max(0, $v.Revision)) }
      if ((& $n $a) -ge (& $n $b)) { continue }
    } elseif (-not $now) { continue }
    # Schon geladen, aber noch nicht aktiv: Windows wechselt erst, wenn das Programm geschlossen ist
    $cmd = $p[4]; $ready = $Detail -and $own -and (Get-PoshInstalled $p[1] -Staged) -eq $p[3] -and $p[1] -notin 'Microsoft.PowerShell', 'Microsoft.WindowsTerminal.Canary'
    if ($ready) { $cmd = 'Schon heruntergeladen. Wird aktiv, wenn alle Fenster davon geschlossen sind.' }
    $name = $p[0] -replace '\s+v?\d+(\.\d+)+$' -replace '^Windows[- ]Terminal$', 'Windows Terminal' -replace '^Intelligentes Terminal$', 'Intelligent Terminal'
    @{ Id = $p[1]; Name = $name; Shell = $own; Now = $now; New = $p[3]; Command = $cmd }
  }
}

# Startet die Pruefung unsichtbar, wenn die letzte aelter als 4 Stunden ist (nach einem Fehlschlag fruehestens nach 1 Stunde)
function global:Start-PoshUpdateCheck {
  $try = "$($PoshNext.Data)\updates-versuch.txt"; $now = [DateTime]::Now
  if ([IO.File]::GetLastWriteTime("$($PoshNext.Data)\updates.txt") -gt $now.AddHours(-4) -or [IO.File]::GetLastWriteTime($try) -gt $now.AddHours(-1)) { return }
  [IO.File]::WriteAllText($try, "$now")
  $i = [Diagnostics.ProcessStartInfo]::new('pwsh'); $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.WorkingDirectory = $PoshNext.Data
  foreach ($a in '-NoLogo', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', "$($PoshNext.Root)\UpdateCheck.ps1", '-Data', $PoshNext.Data) { $i.ArgumentList.Add($a) }
  [Diagnostics.Process]::Start($i).Dispose()
}

# Laedt die Themes unsichtbar neu, wenn das letzte Mal aelter als 20 Stunden ist (nach einem Fehlschlag fruehestens nach 1 Stunde)
function global:Start-PoshThemeUpdate {
  if (-not $PoshNext.AutoThemes) { return }
  $try = "$($PoshNext.Data)\themes-versuch.txt"; $now = [DateTime]::Now
  if ([IO.File]::GetLastWriteTime("$($PoshNext.Data)\themes-update.txt") -gt $now.AddHours(-20) -or [IO.File]::GetLastWriteTime($try) -gt $now.AddHours(-1)) { return }
  [IO.File]::WriteAllText($try, "$now")
  $i = [Diagnostics.ProcessStartInfo]::new('pwsh'); $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.WorkingDirectory = $PoshNext.Data
  foreach ($a in '-NoLogo', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', "$($PoshNext.Root)\ThemeAutoUpdate.ps1", '-Data', $PoshNext.Data) { $i.ArgumentList.Add($a) }
  [Diagnostics.Process]::Start($i).Dispose()
}
# Eine Zeile nach der Startkarte, einmal je Lauf und nur, wenn es etwas zu sagen gibt
function global:Get-PoshThemeNotice {
  $f = "$($PoshNext.Data)\themes-update.txt"; $seen = "$($PoshNext.Data)\themes-gesehen.txt"
  if (-not [IO.File]::Exists($f) -or [IO.File]::GetLastWriteTimeUtc($seen) -ge [IO.File]::GetLastWriteTimeUtc($f)) { return }
  [IO.File]::WriteAllText($seen, '')
  $x = [IO.File]::ReadAllText($f).Split("`t"); if ($x.Count -ne 3) { return }
  $parts = @(); $n = [int]$x[0]
  if ($n) { $parts += if ($n -eq 1) { '1 Theme wurde aktualisiert' } else { "$n Themes wurden aktualisiert" } }
  if ($x[2]) { $parts += "nicht übernommen, weil neu mit eigenen Befehlen: $($x[2])" }
  if ($parts) { "$([char]27)[38;2;150;156;168m  $([char]0x2191) $($parts -join '; ')$([char]27)[0m`n" }
}

# Text fuer poshupdate: oben die eigene Shell (auch wenn aktuell), darunter andere Programme
function global:Get-PoshUpdateText {
  $e = [char]27; $reset = "$e[0m"; $red = "$e[38;2;229;48;74m"; $txt = "$e[38;2;236;238;242m"; $dim = "$e[38;2;150;156;168m"; $gold = "$e[38;2;255;190;80m"; $green = "$e[38;2;110;200;130m"; $bold = "$e[1m"
  $f = "$($PoshNext.Data)\updates.txt"; $PoshNext.Packages = $null
  $u = @(Get-PoshUpdates -Detail); $checked = [IO.File]::ReadAllLines($f) | ForEach-Object { $_.Split("`t")[1] }
  $short = { param($v) $v -replace '^(\d+\.\d+\.\d+)\.0$', '$1' }
  $out = [Text.StringBuilder]::new(); $add = { param($s) [void]$out.Append($s).Append($reset).Append("`n") }
  $item = { param($x) & $add "  $gold↑ $txt$($x.Name.PadRight(22))$dim$((& $short $x.Now).PadRight(14))$gold→ $(& $short $x.New)"; & $add "    $dim$($x.Command)" }
  & $add ''
  & $add "  $txt${bold}Deine Shell"
  $term = Get-PoshTerminal
  $names = [ordered]@{ 'Microsoft.PowerShell' = 'PowerShell'; 'JanDeDobbeleer.OhMyPosh' = 'oh-my-posh' }
  if ($term) { $names[$term] = @{ 'Microsoft.WindowsTerminal.Canary' = 'Terminal Canary'; 'Microsoft.WindowsTerminal.Preview' = 'Terminal Preview'; 'Microsoft.IntelligentTerminal' = 'Intelligent Terminal' }[$term] ?? 'Windows Terminal' }
  foreach ($id in $names.Keys) {
    $hit = $u.Where({ $_.Id -eq $id })
    if ($hit) { & $item $hit[0]; continue }
    # "aktuell" nur, wenn wirklich geprueft wurde. Terminals ausser Canary kommen ueber winget.
    $ok = $id -in $checked -or ('winget-ok' -in $checked -and $id -eq $term -and $id -ne 'Microsoft.WindowsTerminal.Canary')
    & $add "  $(if ($ok) { "$green✓" } else { "${dim}?" }) $txt$($names[$id].PadRight(22))$dim$((& $short (Get-PoshInstalled $id)).PadRight(14))$(if ($ok) { "${green}aktuell" } else { 'nicht geprüft' })"
  }
  $rest = @($u | Where-Object { -not $_.Shell })
  if ($rest) { & $add ''; & $add "  $txt${bold}Andere Programme"; foreach ($x in $rest) { & $item $x } }
  & $add ''
  & $add "  ${dim}Stand $([IO.File]::GetLastWriteTime($f).ToString('dd.MM. HH:mm')) Uhr    ${red}poshupdate -Neu$dim prüft sofort"
  & $add ''
  $out.ToString()
}

# Zeigt Updates mit Befehlen zum Kopieren. Installiert selbst nichts.
# Ist der gespeicherte Stand aelter als eine Stunde, wird vorher neu geprueft; -Neu prueft immer.
function global:poshupdate([switch]$Neu) {
  $f = "$($PoshNext.Data)\updates.txt"
  # Fehlt die Datei, liefert GetLastWriteTime das Jahr 1601, also wird auch dann geprueft
  if ($Neu -or [IO.File]::GetLastWriteTime($f) -lt [DateTime]::Now.AddHours(-1)) {
    $before = [IO.File]::GetLastWriteTime($f)
    Write-Host '  Suche nach Updates, das dauert etwa 20 Sekunden ...' -ForegroundColor DarkGray
    pwsh -NoLogo -NoProfile -ExecutionPolicy Bypass -File "$($PoshNext.Root)\UpdateCheck.ps1" -Data $PoshNext.Data
    if ([IO.File]::GetLastWriteTime($f) -eq $before) { Write-Host '  Die Prüfung hat nicht geklappt. Bist du online?' -ForegroundColor Yellow }
  }
  if ([IO.File]::Exists($f)) { [Console]::Write((Get-PoshUpdateText)) }
}
# Startet CanaryUpdate.ps1 ueber WMI: so gehoert der Prozess nicht zum Terminal und ueberlebt das Schliessen
function global:Start-PoshCanaryHelper([string]$Uri, [switch]$Test) {
  $line = "`"$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe`" -NoLogo -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$($PoshNext.Root)\CanaryUpdate.ps1`" -Data `"$($PoshNext.Data)`" -Uri `"$Uri`""
  if ($Test) { $line += ' -Test' }
  $hidden = New-CimInstance -CimClass (Get-CimClass Win32_ProcessStartup) -Property @{ ShowWindow = [uint16]0 } -ClientOnly
  Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $line; ProcessStartupInformation = $hidden }
}
# Installiert die neueste Canary-Version sofort, statt auf das zweimalige Neustarten zu warten. Fragt vorher.
function global:canaryupdate {
  $now = Get-PoshInstalled 'Microsoft.WindowsTerminal.Canary'
  if (-not $now) { Write-Host '  Terminal Canary ist nicht installiert.' -ForegroundColor Yellow; return }
  try {
    $r = Invoke-WebRequest 'https://aka.ms/terminal-canary-installer' -TimeoutSec 20
    $text = if ($r.Content -is [byte[]]) { [Text.Encoding]::UTF8.GetString($r.Content) } else { $r.Content }
    $x = [xml]$text.TrimStart([char]0xFEFF)
    $uri = "$($x.AppInstaller.Uri)"
    if ($uri -notmatch '^https://[^\s"]+\.appinstaller$' -or "$($x.AppInstaller.MainBundle.Uri)" -notmatch 'WindowsTerminalCanary_(\d+(\.\d+){3})_') { throw 'unerwartete Antwort' }
    $new = $Matches[1]
  } catch { Write-Host '  Die neueste Version ließ sich nicht abfragen. Bist du online?' -ForegroundColor Yellow; return }
  if ([version]$now -ge [version]$new) { Write-Host "  Terminal Canary ist aktuell ($now)." -ForegroundColor Green; return }
  Write-Host "  Terminal Canary $now  →  $new"
  Write-Host '  Dabei schließen sich ALLE Canary-Fenster. Laufende Befehle darin brechen ab.' -ForegroundColor Yellow
  $f = "$($PoshNext.Data)\canary-workspace.txt"
  if ([IO.File]::Exists($f)) { Write-Host "  Danach öffnet sich deine Sammlung »$([IO.File]::ReadAllText($f).Trim())«." -ForegroundColor DarkGray }
  if ((Read-Host '  Jetzt aktualisieren? (j/n)') -notmatch '^\s*(j|ja|y|yes)\s*$') { Write-Host '  Abgebrochen, nichts geändert.' -ForegroundColor DarkGray; return }
  $res = Start-PoshCanaryHelper $uri
  if ($res.ReturnValue -ne 0) { Write-Host "  Der Helfer ließ sich nicht starten (Code $($res.ReturnValue))." -ForegroundColor Yellow; return }
  Write-Host '  Läuft. Gleich schließt sich Canary und öffnet sich danach neu.' -ForegroundColor DarkGray
}

function global:Show-PoshCard([ValidateSet('Zeile', 'Karte', 'Dashboard')][string]$Style = 'Karte') {
  $e = [char]27; $d = Get-PoshCardData
  $rgb = { param($hex) $v = [Convert]::ToInt32($hex.Substring(1), 16); "$($v -shr 16);$(($v -shr 8) -band 255);$($v -band 255)" }
  $reset = "$e[0m"; $red = "$e[38;2;229;48;74m"; $txt = "$e[38;2;236;238;242m"; $dim = "$e[38;2;150;156;168m"; $line = "$e[38;2;78;83;94m"; $bold = "$e[1m"
  $dots = -join ($d.Colors | ForEach-Object { "$e[38;2;$(& $rgb $_)m● " })
  $len = { param($s) ($s -replace "$e\[[\d;]*m", '').Length }
  $out = [Text.StringBuilder]::new(); $add = { param($s) [void]$out.Append($s).Append($reset).Append("`n") }
  $width = 80; try { $width = [Console]::WindowWidth } catch {}

  if ($Style -eq 'Zeile' -or $width -lt 72) {
    & $add "$red$([char]0xE0B6)$e[48;2;229;48;74m$e[38;2;255;255;255m$bold$($d.Theme)$reset$red$([char]0xE0B4)$reset  $dots $dim PowerShell $txt$($PSVersionTable.PSVersion)$dim   $($d.Date)   ${red}mythemes$dim öffnet die Themes"
  }
  elseif ($Style -eq 'Karte') {
    $w = 72
    $row = { param($left, $right = '') $gap = [Math]::Max(1, $w - 4 - (& $len $left) - (& $len $right)); & $add "$line│$reset  $left$(' ' * $gap)$right  $line│" }
    $foot = " ${red}mythemes$dim Themes wechseln    ${red}poshinfo$dim Details "
    & $add "$line╭$('─' * $w)╮"
    & $row "$red$bold❯ $txt$($d.Theme)$reset  $dots" "$dim$($d.Date)"
    & $row ''
    & $row "${dim}PowerShell $txt$($PSVersionTable.PSVersion)    ${dim}oh-my-posh $txt$($d.Omp)    ${dim}Themes $txt$($d.Themes)"
    & $row "${dim}Frei auf C: $txt$([int]$d.DiskFree) GB    ${dim}RAM $txt$([int]($d.Ram * 100)) %    ${dim}PC läuft seit $txt$($d.Up)"
    & $add "$line╰──$foot$line$('─' * ($w - 2 - (& $len $foot)))╯"; & $add ''
  }
  else {
    # Zeichen ">_" aus Halbbloecken mit Farbverlauf, daneben die Werte
    $logo = '██▄       ', ' ▀██▄     ', '   ▀██▄   ', '   ▄██▀   ', ' ▄██▀     ', '██▀  ▄▄▄▄▄'
    $grad = '255;96;112', '246;78;98', '236;60;84', '220;31;60', '196;22;50', '172;14;42'
    $bar = {
      param([double]$v) $n = [int][Math]::Round([Math]::Clamp($v, [double]0, [double]1) * 20)
      $c = if ($v -gt 0.9) { '255;170;0' } else { '229;48;74' }
      "$e[38;2;${c}m$('━' * $n)$line$('━' * (20 - $n))"
    }
    $info = @(
      "$txt$bold$($d.Theme)$reset  $dots"
      "$dim$($d.Date), PC läuft seit $($d.Up)"
      "${dim}Laufwerk C  $(& $bar $d.DiskUsed)  $txt$([int]$d.DiskFree) GB frei"
      "${dim}Speicher    $(& $bar $d.Ram)  $txt$([int]($d.Ram * 100)) % belegt"
      "${dim}PowerShell $txt$($PSVersionTable.PSVersion)   ${dim}oh-my-posh $txt$($d.Omp)   ${dim}Themes $txt$($d.Themes)"
      "${red}mythemes$dim Themes wechseln    ${red}poshinfo$dim Details"
    )
    & $add ''
    for ($i = 0; $i -lt 6; $i++) { & $add "  $e[38;2;$($grad[$i])m$($logo[$i])$reset    $($info[$i])" }
    # Update-Hinweis: Shell-Programme mit Namen, der Rest als Anzahl, passend zur Fensterbreite
    $ups = @(Get-PoshUpdates)
    if ($ups) {
      $gold = "$e[38;2;255;190;80m"; $s = "$gold↑ Update  "; $rest = 0
      foreach ($u in $ups) {
        $part = "$txt$($u.Name) $gold$($u.New -replace '^(\d+\.\d+\.\d+)\.0$', '$1')$reset   "
        if ($u.Shell -and 16 + (& $len $s) + (& $len $part) + 24 -le $width) { $s += $part } else { $rest++ }
      }
      if ($rest) { $s += "$dim" + $(if ($rest -lt $ups.Count) { '+' }) + "$rest " + $(if ($rest -lt $ups.Count) { 'weitere' } elseif ($rest -eq 1) { 'Programm' } else { 'Programme' }) + '   ' }
      & $add "$(' ' * 16)$s${red}poshupdate"
    }
    & $add ''
  }
  $out.ToString()
}

# Die technischen Angaben der alten Karte, nur noch auf Wunsch
function global:poshinfo {
  [ordered]@{ Theme = $PoshNext.Name; Quelle = $PoshNext.File; Daten = $PoshNext.Data; Programm = $PoshNext.Root; Terminal = $(if ($x = Get-PoshTerminal) { "$x $(Get-PoshInstalled $x)" } else { 'nicht erkannt' }); 'oh-my-posh' = (Get-Command oh-my-posh -ErrorAction Ignore).Source
    'Profil geladen in' = "$($PoshNext.ProfileMs) ms"; 'oh-my-posh geladen in' = "$($PoshNext.LoadMs) ms" }
}
