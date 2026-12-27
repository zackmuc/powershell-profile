# Startet eine echte Konsole mit profile-next.ps1 und protokolliert Zeiten, Bildschirm und Theme-Wechsel.
# Das gewaehlte Theme des Prototyps wird danach wiederhergestellt.
$data = if ($env:POSHNEXT_DATA) { $env:POSHNEXT_DATA } else { "$HOME\.posh-next" }; $log = "$data\konsole.txt"; $active = "$data\active.json"
. "$PSScriptRoot\..\ThemeLib.ps1"
$t2 = New-ThemeItem 'atomic' 'https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes/atomic.omp.json' 'J'
$file2 = Get-ThemeFile $t2
$before = if ([IO.File]::Exists($active)) { [IO.File]::ReadAllText($active) }
[IO.File]::Delete($log)
$code = @"
. '$PSScriptRoot\..\profile-next.ps1'
`$global:n = 0
`$null = Register-EngineEvent PowerShell.OnIdle -Action {
  if (-not `$PoshNext.ReadyMs) { return }
  `$global:n++
  if (`$n -ne 4) { return }
  `$ui = `$Host.UI.RawUI; `$w = `$ui.WindowSize.Width
  `$buf = `$ui.GetBufferContents([Management.Automation.Host.Rectangle]::new(0, 0, `$w - 1, [Console]::CursorTop + 1))
  `$scr = (0..(`$buf.GetLength(0) - 1) | ForEach-Object { `$r = `$_; '[' + (-join (0..(`$w - 1) | ForEach-Object { `$buf[`$r, `$_].Character })).TrimEnd() }) -join [char]10
  [IO.File]::WriteAllText('$active', (@{ Name = 'atomic'; Url = 'x'; File = '$file2' } | ConvertTo-Json)); Start-Sleep -Milliseconds 100
  `$b = prompt; `$c = prompt
  [IO.File]::WriteAllText('$log', "Erster Prompt nach `$(`$PoshNext.FirstPromptMs) ms, Theme fertig nach `$(`$PoshNext.ReadyMs) ms (Profil `$(`$PoshNext.ProfileMs), oh-my-posh `$(`$PoshNext.LoadMs)) Fehler: `$(`$PoshNext.Error) `$(`$Error | Select-Object -First 3 | Out-String)``n--- Bildschirm``n`$scr``n--- nach Theme-Wechsel (1. und 2. Prompt)``n`$b``n---``n`$c")
  [Environment]::Exit(0)
}
"@
try {
$q = Start-Process pwsh -ArgumentList '-NoLogo', '-NoProfile', '-NoExit', '-EncodedCommand', ([Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($code))) -WindowStyle Minimized -PassThru -WorkingDirectory $HOME
if (-not $q.WaitForExit(20000)) { 'Zeitlimit'; $q.Kill() }
if ([IO.File]::Exists($log)) { [IO.File]::ReadAllText($log) -replace "`e\[[\d;]*m", '' -replace "`e", '^' }
} finally { if ($before) { [IO.File]::WriteAllText($active, $before) } else { [IO.File]::Delete($active) } }
