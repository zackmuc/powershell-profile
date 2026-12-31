# CanaryUpdate.ps1 - installiert die neueste Version von Terminal Canary und oeffnet es danach wieder.
# Gestartet von "canaryupdate": unsichtbar, in Windows PowerShell und ausserhalb von Canary,
# weil dabei alle Canary-Fenster schliessen. Nur ASCII, Windows PowerShell liest die Datei ohne BOM.
# Mit -OpenOnly (Autostart nach der Anmeldung) wird nichts installiert, nur die Fenstersammlung geoeffnet.
param(
  [string]$Data = "$HOME\.posh-next",
  [string]$Uri,
  [string]$State = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalCanary_8wekyb3d8bbwe\LocalState\state.json",
  [switch]$OpenOnly,
  [switch]$Test   # nichts installieren und nichts oeffnen, nur protokollieren
)
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
$log = if ($OpenOnly) { "$Data\canary-start.txt" } else { "$Data\canary-update.txt" }
function Write-Log([string]$Text) { Add-Content -LiteralPath $log -Value "$(Get-Date -Format 'dd.MM. HH:mm:ss') $Text" -Encoding UTF8 }
function Test-Canary { [bool](Get-Process WindowsTerminal -ErrorAction SilentlyContinue | Where-Object { $_.Path -like '*\Microsoft.WindowsTerminalCanary_*' }) }

# Gespeicherte Fenstersammlung, die auf jeden Fall aufgehen soll (Name in canary-workspace.txt)
$name = "$(Get-Content -LiteralPath "$Data\canary-workspace.txt" -Encoding UTF8 -ErrorAction SilentlyContinue | Select-Object -First 1)".Trim()
if ($name.Contains('"')) { $name = '' }

# Merkt Canary sich selbst, die Sammlung beim Start zu oeffnen, reicht ein normaler Start. Sonst gezielt oeffnen,
# nicht beides: ein zweiter Aufruf haengt an das offene Fenster einen zusaetzlichen Tab.
function Open-Canary {
  $restores = $false
  if ($name) {
    try {
      $saved = Get-Content -LiteralPath $State -Raw -Encoding UTF8 | ConvertFrom-Json
      $restores = [bool]@($saved.persistedWindowLayouts | ForEach-Object { $_.tabLayout } | Where-Object { $_.action -eq 'openWorkspace' -and $_.name -eq $name }).Count
    } catch {}
  }
  if ($name -and -not $restores) {
    Write-Log "oeffne Sammlung $name"
    if (-not $Test) { Start-Process "$env:LOCALAPPDATA\Microsoft\WindowsApps\Microsoft.WindowsTerminalCanary_8wekyb3d8bbwe\wt.exe" -ArgumentList '-w', "`"$name`"" }
  } else {
    Write-Log 'oeffne Canary'
    if (-not $Test) { Start-Process 'shell:AppsFolder\Microsoft.WindowsTerminalCanary_8wekyb3d8bbwe!App' }
  }
}

Set-Content -LiteralPath $log -Value "$(Get-Date -Format 'dd.MM. HH:mm:ss') Start" -Encoding UTF8

if ($OpenOnly) {
  if (-not $name) { Write-Log 'keine Sammlung eingetragen'; return }
  if (-not $Test) { Start-Sleep -Seconds 10 }   # Windows und Netzwerk erst fertig werden lassen
  # Laeuft Canary schon (Windows hat es selbst wieder gestartet), nichts doppelt oeffnen
  if (-not $Test -and (Test-Canary)) { Write-Log 'Canary laeuft schon'; return }
  Open-Canary
  return
}

if (-not $Uri) { Write-Log 'Fehler: keine Adresse'; return }
Start-Sleep -Seconds 3   # die Meldung in der Konsole soll noch zu lesen sein
$wasOpen = Test-Canary
$done = $false
try {
  if (-not $Test) { Add-AppxPackage -AppInstallerFile $Uri -ForceTargetApplicationShutdown }
  $done = $true
  Write-Log 'fertig'
} catch {
  Write-Log "Fehler: $($_.Exception.Message)"
  if (-not $Test) { [void](New-Object -ComObject WScript.Shell).Popup("Das Canary-Update hat nicht geklappt.`n`n$($_.Exception.Message)", 0, 'posh-next', 48) }
}
# Wieder oeffnen, was vorher offen war; mit Sammlung auch, wenn Canary vorher zu war
if (-not ($wasOpen -or ($name -and $done))) { return }
if (-not $Test) { Start-Sleep -Seconds 2; if (Test-Canary) { return } }
Open-Canary
