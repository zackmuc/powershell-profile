# Start-Konsole.ps1 - oeffnet eine Konsole mit der schnellen Startvariante.
#   pwsh -NoProfile -ExecutionPolicy Bypass -File .\Start-Konsole.ps1
Start-Process pwsh -WorkingDirectory $HOME -ArgumentList '-NoLogo', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-Command', ". '$PSScriptRoot\profile-next.ps1'"
