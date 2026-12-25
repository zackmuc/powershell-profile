# Zeichnet das Theme fcb-live in allen Spielphasen (fuer screenshots\github\10-fcb-live.png).
param([string]$OutDir = "$PSScriptRoot\..\screenshots")
Add-Type -AssemblyName PresentationCore, PresentationFramework, WindowsBase
$env:POSHNEXT_MASK = '1'; . "$PSScriptRoot\..\ThemeLib.ps1"
$OutDir = [IO.Path]::GetFullPath($OutDir); $theme = [IO.Path]::GetFullPath("$PSScriptRoot\..\themes\fcb-live.omp.json")
if (-not [IO.Directory]::Exists("$DemoDir\.git")) { git init -q -b main $DemoDir 2>$null }
$draw = {
  param($name, $mode, $text, $width)
  $svg = "$OutDir\$name.svg"; [IO.File]::Delete($svg)
  $psi = [Diagnostics.ProcessStartInfo]::new('oh-my-posh.exe'); foreach ($a in 'config', 'export', 'image', '--config', $theme, '--output', $svg, '--terminal-width', "$width") { $psi.ArgumentList.Add($a) }
  $psi.Environment['HOME'] = $psi.Environment['USERPROFILE'] = [IO.Path]::GetDirectoryName($DemoDir); $psi.WorkingDirectory = $DemoDir; $psi.CreateNoWindow = $true; $psi.UseShellExecute = $false
  $psi.Environment['POSH_FCB'] = $text; $psi.Environment['POSH_FCB_MODE'] = $mode
  [Diagnostics.Process]::Start($psi).WaitForExit()
  $p = ConvertFrom-PromptSvg $svg; $w = $p.Width + 40; $h = $p.Height + 44; $s = 1.6
  $dv = [Windows.Media.DrawingVisual]::new(); $dc = $dv.RenderOpen()
  $dc.DrawRectangle([Windows.Media.SolidColorBrush]::new([Windows.Media.Color]::FromRgb(21, 21, 21)), $null, [Windows.Rect]::new(0, 0, $w, $h))
  $dc.DrawImage($p.Image, [Windows.Rect]::new(20, 22, $p.Width, $p.Height)); $dc.Close()
  $r = [Windows.Media.Imaging.RenderTargetBitmap]::new([int]($w * $s), [int]($h * $s), 96 * $s, 96 * $s, 'Pbgra32'); $r.Render($dv)
  $e = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($r)); $f = [IO.File]::Create("$OutDir\$name.png"); $e.Save($f); $f.Dispose(); [IO.File]::Delete($svg)
}
& $draw 'fcb-next' 'next' 'Di 05.01. 18:15  Bayern – Ajax  Testspiel' 92
& $draw 'fcb-live' 'live' "LIVE 63'  Bayern 2:1 Leverkusen" 92
& $draw 'fcb-done' 'done' 'Ende  Bayern 3:1 Leverkusen' 92
