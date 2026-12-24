# Oeffnet eine echte neue Konsole mit dem Prototyp und fotografiert nur deren Fenster:
# einmal sobald man tippen kann, einmal wenn das Theme geladen ist. Schliesst sie danach selbst.
param([string]$OutDir = "$PSScriptRoot\..\screenshots")
Add-Type -AssemblyName System.Drawing
Add-Type 'using System;using System.Runtime.InteropServices;public static class Foto{[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Ri,B;}[DllImport("user32.dll")]public static extern bool SetProcessDPIAware();[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool PrintWindow(IntPtr h,IntPtr dc,uint f);}'
[void][Foto]::SetProcessDPIAware()
$OutDir = [IO.Path]::GetFullPath($OutDir); $tmp = "$HOME\.posh-next\foto"
foreach ($x in 'fenster', 'bereit', 'ende') { [IO.File]::Delete("$tmp-$x.txt") }
$code = @"
. '$PSScriptRoot\..\profile-next.ps1'
`$w = `$PoshNext.Win32
[IO.File]::WriteAllText('$tmp-fenster.txt', `$(if (`$w) { "`$(`$w::GetAncestor(`$w::GetConsoleWindow(), 3))" } else { '0' }))
`$null = Register-EngineEvent PowerShell.OnIdle -Action {
  if (`$PoshNext.ReadyMs -and -not [IO.File]::Exists('$tmp-bereit.txt')) { [IO.File]::WriteAllText('$tmp-bereit.txt', "tippbereit `$(`$PoshNext.FirstPromptMs) ms, Theme fertig `$(`$PoshNext.ReadyMs) ms, Terminal `$(`$PoshNext.Terminal), Fehler: `$(`$PoshNext.Error)") }
  if ([IO.File]::Exists('$tmp-ende.txt')) { [Environment]::Exit(0) }
}
"@
$shoot = {
  param($h, $name)
  $r = [Foto+R]::new(); [void][Foto]::GetWindowRect($h, [ref]$r); $b = [Drawing.Bitmap]::new($r.Ri - $r.L, $r.B - $r.T)
  $g = [Drawing.Graphics]::FromImage($b); $dc = $g.GetHdc(); $ok = [Foto]::PrintWindow($h, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
  $b.Save("$OutDir\$name.png"); "$name $($b.Width)x$($b.Height) $ok"; $b.Dispose()
}
$wait = { param($f, $s) $t = [Diagnostics.Stopwatch]::StartNew(); while (-not [IO.File]::Exists($f) -and $t.Elapsed.TotalSeconds -lt $s) { Start-Sleep -Milliseconds 40 }; [IO.File]::Exists($f) }
$env:NO_COLOR = $null  # sonst erbt die Konsole abgeschaltete Farben
$q = Start-Process pwsh -PassThru -WorkingDirectory $HOME -ArgumentList '-NoLogo', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-EncodedCommand', ([Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($code)))
try {
  if (-not (& $wait "$tmp-fenster.txt" 15)) { 'Konsole nicht gestartet'; return }
  Start-Sleep -Milliseconds 250; $h = [IntPtr][long][IO.File]::ReadAllText("$tmp-fenster.txt")
  if ($h -eq [IntPtr]::Zero) { 'Kein Terminal-Fenster gefunden'; return }
  & $shoot $h 'foto-1-tippbereit'
  if (& $wait "$tmp-bereit.txt" 15) { Start-Sleep -Milliseconds 700; & $shoot $h 'foto-2-fertig'; [IO.File]::ReadAllText("$tmp-bereit.txt") } else { 'Theme nicht fertig geworden' }
} finally {
  [IO.File]::WriteAllText("$tmp-ende.txt", ''); if (-not $q.WaitForExit(5000)) { $q.Kill() }
  foreach ($x in 'fenster', 'bereit', 'ende') { [IO.File]::Delete("$tmp-$x.txt") }
}
