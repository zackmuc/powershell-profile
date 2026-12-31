# CanaryAutostart.ps1 - oeffnet nach jeder Windows-Anmeldung die Fenstersammlung aus canary-workspace.txt.
# Legt dafuer eine Verknuepfung im Autostart-Ordner an; "-Remove" loescht sie wieder.
param([switch]$Remove)
$link = Join-Path ([Environment]::GetFolderPath('Startup')) 'posh-next Canary.lnk'
if ($Remove) {
  if (Test-Path -LiteralPath $link) { Remove-Item -LiteralPath $link }
  "Autostart entfernt."; return
}
$s = (New-Object -ComObject WScript.Shell).CreateShortcut($link)
$s.TargetPath = "$env:SystemRoot\System32\conhost.exe"   # --headless: kein aufblitzendes Fenster
$s.Arguments = "--headless `"$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe`" -NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $PSScriptRoot 'CanaryUpdate.ps1')`" -OpenOnly"
$s.Description = 'posh-next: oeffnet die Fenstersammlung in Terminal Canary'
$s.Save()
"Autostart angelegt: $link"
