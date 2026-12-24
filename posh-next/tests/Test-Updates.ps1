# Prueft den Update-Hinweis mit erfundenen Daten in einem eigenen Ordner.
$tmp = "$([IO.Path]::GetTempPath())posh-updates-test"; [void][IO.Directory]::CreateDirectory($tmp)
$global:PoshNext = @{ Data = $tmp; Root = "$PSScriptRoot\.."; Name = 'mojada'; File = '' }
. "$PSScriptRoot\..\StartCard.ps1"
$ps = "$($PSVersionTable.PSVersion)"; $omp = Get-PoshInstalled 'JanDeDobbeleer.OhMyPosh'; $wt = Get-PoshInstalled 'Microsoft.WindowsTerminal'
"Installiert: PowerShell $ps, oh-my-posh $omp, Terminal $wt"
$T = "`t"
$global:PoshNext.Terminal = 'Microsoft.WindowsTerminal'
$cases = [ordered]@{
  'keine Datei'          = $null, 0
  'leere Datei'          = @(), 0
  'alles aktuell'        = @("PowerShell${T}Microsoft.PowerShell$T$T$ps${T}c", "oh-my-posh${T}JanDeDobbeleer.OhMyPosh$T$T$omp${T}c"), 0
  'Terminal erledigt'    = @("Windows-Terminal${T}Microsoft.WindowsTerminal${T}1.0.0.0$T$wt${T}c"), 0
  'oh-my-posh neu'       = @("oh-my-posh${T}JanDeDobbeleer.OhMyPosh$T${T}99.1.0${T}c"), 1
  'nur Fremdprogramme'   = @("A${T}a.a${T}1.0${T}2.0${T}c", "B${T}b.b${T}1.0${T}2.0${T}c"), 2
  'alles neu'            = @("PowerShell${T}Microsoft.PowerShell$T${T}99.0.0${T}c", "oh-my-posh${T}JanDeDobbeleer.OhMyPosh$T${T}99.1.0${T}c", "Windows-Terminal${T}Microsoft.WindowsTerminal${T}1.0${T}99.0.0.0${T}c", "A${T}a.a${T}1.0${T}2.0${T}c"), 4
  'kaputte Zeile'        = @('Unsinn', ''), 0
}
foreach ($k in $cases.Keys) {
  $f = "$tmp\updates.txt"; [IO.File]::Delete($f)
  if ($null -ne $cases[$k][0]) { [IO.File]::WriteAllLines($f, [string[]]$cases[$k][0]) }
  $n = @(Get-PoshUpdates).Count; $card = (Show-PoshCard Dashboard) -replace "`e\[[\d;]*m", ''
  $line = @($card -split "`n" | Where-Object { $_ -match 'poshupdate' })
  $good = $n -eq $cases[$k][1] -and [bool]$line.Count -eq [bool]$n
  "{0} {1,-20} {2} {3}" -f $(if ($good) { 'OK    ' } else { 'FEHLER' }), $k, $n, "$line".Trim()
}
# Alle drei Terminals haben ein Update: es darf nur das laufende erscheinen
[IO.File]::WriteAllLines("$tmp\updates.txt", [string[]]@("Windows-Terminal${T}Microsoft.WindowsTerminal${T}1.0${T}99.0.0.1${T}c", "Terminal Canary${T}Microsoft.WindowsTerminal.Canary$T${T}99.0.0.2${T}c", "Intelligentes Terminal${T}Microsoft.IntelligentTerminal${T}0.1${T}99.0.0.3${T}c"))
$real = 'C:\Program Files\WindowsApps\Microsoft.WindowsTerminal_1.25.3521.0_x64__8wekyb3d8bbwe\WindowsTerminal.exe', 'C:\Program Files\WindowsApps\Microsoft.WindowsTerminalCanary_1.27.3491.0_x64__8wekyb3d8bbwe\WindowsTerminal.exe', 'C:\Program Files\WindowsApps\Microsoft.IntelligentTerminal_0.3.3491.0_x64__8wekyb3d8bbwe\WindowsTerminal.exe'
foreach ($n in 1..3) {
  $global:PoshNext.Terminal = ConvertTo-PoshTerminalId $real[$n - 1]; $u = @(Get-PoshUpdates)
  "{0} nur {1,-34} {2}" -f $(if ($u.Count -eq 1 -and $u[0].New -eq "99.0.0.$n") { 'OK    ' } else { 'FEHLER' }), $PoshNext.Terminal, "$($u.Name) $($u.New)"
}
# poshupdate: offenes Update nie als aktuell melden, ohne Pruefung nie "aktuell" behaupten
$global:PoshNext.Terminal = 'Microsoft.WindowsTerminal.Canary'
$x = ((Get-PoshUpdateText) -replace "`e\[[\d;]*m", '') -split "`n"
"{0} poshupdate zeigt Canary-Update" -f $(if ($x -match '↑ Terminal Canary.*→ 99\.0\.0\.2' -and -not ($x -match 'Canary.*aktuell')) { 'OK    ' } else { 'FEHLER' })
"{0} poshupdate ungeprueft: {1}" -f $(if ($x -match '\? oh-my-posh.*nicht geprüft') { 'OK    ' } else { 'FEHLER' }), "$($x -match 'oh-my-posh')".Trim()
function global:Get-PoshTerminal { '' }
"{0} unbekanntes Terminal: {1} Hinweise" -f $(if (@(Get-PoshUpdates).Count) { 'FEHLER' } else { 'OK    ' }), @(Get-PoshUpdates).Count
[IO.File]::Delete("$tmp\updates.txt")
