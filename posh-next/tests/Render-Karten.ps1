# Zeichnet die echte Ausgabe der Startkarten (ANSI) als PNG, in Terminal-Farben deiner Konsole.
param([string]$OutDir = "$PSScriptRoot\..\screenshots")
Add-Type -AssemblyName PresentationCore, PresentationFramework, WindowsBase
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$global:PoshNext = @{ Data = "$HOME\.posh-next"; Root = "$PSScriptRoot\.."; Name = 'mojada'; File = [IO.File]::ReadAllText("$HOME\.posh_last_theme.txt").Trim() }
. "$PSScriptRoot\..\StartCard.ps1"
$null = Show-PoshCard Karte  # Aufwaermen
$cols = 100; $fs = 20.0
$fam = [Windows.Media.FontFamily]::new('FiraCode Nerd Font Mono')
$inv = [Globalization.CultureInfo]::InvariantCulture
$mk = { param($t, $b, $br) [Windows.Media.FormattedText]::new($t, $inv, 'LeftToRight', [Windows.Media.Typeface]::new($fam, 'Normal', $(if ($b) { 'Bold' } else { 'Normal' }), 'Normal'), $fs, $br, $null, 'Ideal', 1.0) }
$probe = & $mk 'M' $false ([Windows.Media.Brushes]::White); $cw = $probe.Width; $ch = [Math]::Round($probe.Height)
$brush = { param($r, $g, $b) [Windows.Media.SolidColorBrush]::new([Windows.Media.Color]::FromRgb($r, $g, $b)) }
$prompt = (oh-my-posh print primary --config $PoshNext.File --shell uni --pwd $HOME --terminal-width $cols) -join "`n"
$prompt = $prompt -replace "`e\][^`a`e]*(`a|`e\\)", ''
$terms = @{ 'poshupdate-canary' = 'Microsoft.WindowsTerminal.Canary'; 'poshupdate-intelligent' = 'Microsoft.IntelligentTerminal'; 'dashboard-canary' = 'Microsoft.WindowsTerminal.Canary'; 'dashboard-intelligent' = 'Microsoft.IntelligentTerminal'; 'dashboard-normal' = 'Microsoft.WindowsTerminal' }
foreach ($style in 'Zeile', 'Karte', 'Dashboard', 'dashboard-canary', 'dashboard-intelligent', 'dashboard-normal', 'poshupdate-canary', 'poshupdate-intelligent') {
  # Die ersten drei ohne Update-Hinweis, danach je Terminal mit den echten Daten
  if ($terms[$style]) { $PoshNext.Terminal = $terms[$style]; $PoshNext.NoUpdates = $false } else { $PoshNext.NoUpdates = $true }
  $sw = [Diagnostics.Stopwatch]::StartNew(); $text = if ($style -like 'poshupdate*') { Get-PoshUpdateText } else { Show-PoshCard ($style -replace '-.*') }; $ms = $sw.Elapsed.TotalMilliseconds
  $lines = ($text.TrimEnd("`n") + "`n" + $prompt.Trim("`n")) -split "`n"
  if ($env:POSHNEXT_MASK) { $lines = $lines | ForEach-Object { [regex]::Replace($_, ([regex]::Escape($env:USERNAME) + '|' + [regex]::Escape($env:COMPUTERNAME)), { param($m) [string]::new([char]0x2588, $m.Length) }, 'IgnoreCase') } }
  $W = $cols * $cw + 40; $H = $lines.Count * $ch + 40
  $dv = [Windows.Media.DrawingVisual]::new(); $dc = $dv.RenderOpen()
  $dc.DrawRectangle((& $brush 40 42 50), $null, [Windows.Rect]::new(0, 0, $W, $H))
  $fg = & $brush 236 238 242; $bg = $null; $bold = $false; $y = 20.0
  foreach ($l in $lines) {
    $x = 20.0
    foreach ($m in [regex]::Matches($l, "`e\[([\d;]*)m|([^`e]+)")) {
      if ($m.Groups[2].Success) {
        # Zelle fuer Zelle, damit Linien und Symbole im Raster stehen
        foreach ($r in $m.Groups[2].Value.EnumerateRunes()) {
          if ($bg) { $dc.DrawRectangle($bg, $null, [Windows.Rect]::new($x, $y, $cw + 0.6, $ch)) }
          $dc.DrawText((& $mk $r.ToString() $bold $fg), [Windows.Point]::new($x, $y)); $x += $cw
        }
        continue
      }
      $p = @($m.Groups[1].Value -split ';' | ForEach-Object { [int]"0$_" })
      for ($i = 0; $i -lt $p.Count; $i++) {
        switch ($p[$i]) {
          0 { $fg = & $brush 236 238 242; $bg = $null; $bold = $false }
          1 { $bold = $true }
          38 { $fg = & $brush $p[$i + 2] $p[$i + 3] $p[$i + 4]; $i += 4 }
          48 { $bg = & $brush $p[$i + 2] $p[$i + 3] $p[$i + 4]; $i += 4 }
          49 { $bg = $null }
        }
      }
    }
    $y += $ch
  }
  $dc.Close()
  $bmp = [Windows.Media.Imaging.RenderTargetBitmap]::new([int]($W * 1.5), [int]($H * 1.5), 144, 144, 'Pbgra32'); $bmp.Render($dv)
  $enc = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
  $fsOut = [IO.File]::Create([IO.Path]::GetFullPath("$OutDir\start-$($style.ToLower()).png")); $enc.Save($fsOut); $fsOut.Dispose()
  "{0}: {1:n1} ms" -f $style, $ms
}
