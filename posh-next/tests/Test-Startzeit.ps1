# Vergleicht echtes Profil und Prototyp, abwechselnd, je 4 echte Konsolenstarts.
# Gemessen ab Prozessstart. "tippbereit" = der erste Prompt steht.
param([int]$Runs = 4)
$log = "$HOME\.posh-next\zeit.txt"
$real = $PROFILE.CurrentUserCurrentHost
$ms = '[int]([DateTime]::Now - [Diagnostics.Process]::GetCurrentProcess().StartTime).TotalMilliseconds'
$variants = [ordered]@{
  # Beim echten Profil wird der erste Prompt nach dem Laden gezeichnet: Zeit direkt danach nehmen
  'Heute'    = ". '$real'; `$global:P0 = `$function:prompt; function global:prompt { `$r = & `$P0; if (-not `$global:T1) { `$global:T1 = $ms }; `$r }; `$null = Register-EngineEvent PowerShell.OnIdle -MaxTriggerCount 1 -Action { [IO.File]::WriteAllText('$log', `"`$T1;`$T1`"); [Environment]::Exit(0) }"
  'Prototyp' = ". '$PSScriptRoot\..\profile-next.ps1'; `$null = Register-EngineEvent PowerShell.OnIdle -Action { if (`$PoshNext.ReadyMs) { [IO.File]::WriteAllText('$log', `"`$(`$PoshNext.FirstPromptMs);`$(`$PoshNext.ReadyMs)`"); [Environment]::Exit(0) } }"
}
$res = foreach ($i in 1..$Runs) {
  foreach ($k in $variants.Keys) {
    [IO.File]::Delete($log)
    $q = Start-Process pwsh -ArgumentList '-NoLogo', '-NoProfile', '-NoExit', '-EncodedCommand', ([Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($variants[$k]))) -WindowStyle Minimized -PassThru -WorkingDirectory $HOME
    if (-not $q.WaitForExit(20000)) { $q.Kill(); "Zeitlimit bei $k"; continue }
    $a, $b = [IO.File]::ReadAllText($log) -split ';'
    [pscustomobject]@{ Variante = $k; Tippbereit = [int]$a; ThemeFertig = [int]$b }
  }
}
$res | Format-Table | Out-String
$res | Where-Object Variante | Group-Object Variante | ForEach-Object { $s = @($_.Group.Tippbereit | Sort-Object); $f = @($_.Group.ThemeFertig | Sort-Object); $m = [Math]::Floor($s.Count / 2); "{0}: tippbereit {1} ms, Theme fertig {2} ms (Median)" -f $_.Name, $s[$m], $f[$m] }
