# Erzeugt geschwaerzte Bilder zum Veroeffentlichen (screenshots\github).
# Benutzer- und Rechnername werden schon beim Zeichnen durch Balken ersetzt; auf echten Fotos
# werden die Stellen uebermalt. Die unverdeckten Bilder bleiben unberuehrt.
param([string]$OldCard = '')
Add-Type -AssemblyName PresentationCore, WindowsBase
$root = [IO.Path]::GetFullPath("$PSScriptRoot\.."); $raw = "$HOME\.posh-next\maske"; $dst = "$root\screenshots\github"
foreach ($x in $raw, $dst) { [void][IO.Directory]::CreateDirectory($x) }
$env:POSHNEXT_MASK = '1'
$arg = '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File'
$a = Start-Process pwsh -ArgumentList ($arg + "`"$root\ThemeManager.ps1`"", '-Shot', "`"$raw`"", '-Mode', 'Dark') -PassThru
$c = Start-Process pwsh -ArgumentList ($arg + "`"$root\tests\Render-Fcb.ps1`"", '-OutDir', "`"$raw`"") -PassThru -WindowStyle Hidden
$b = Start-Process pwsh -ArgumentList ($arg + "`"$root\tests\Render-Karten.ps1`"", '-OutDir', "`"$raw`"") -PassThru -WindowStyle Hidden

# Uebermalt Rechtecke (x, y, Breite, Hoehe) mit Balken
$cover = {
  param($in, $out, $rects)
  $i = [Windows.Media.Imaging.BitmapImage]::new(); $i.BeginInit(); $i.CacheOption = 'OnLoad'; $i.UriSource = [Uri]::new($in); $i.EndInit()
  $dv = [Windows.Media.DrawingVisual]::new(); $dc = $dv.RenderOpen(); $dc.DrawImage($i, [Windows.Rect]::new(0, 0, $i.PixelWidth, $i.PixelHeight))
  $br = [Windows.Media.SolidColorBrush]::new([Windows.Media.Color]::FromRgb(95, 100, 112))
  foreach ($r in $rects) { $dc.DrawRoundedRectangle($br, $null, [Windows.Rect]::new($r[0], $r[1], $r[2], $r[3]), 3, 3) }
  $dc.Close(); $t = [Windows.Media.Imaging.RenderTargetBitmap]::new($i.PixelWidth, $i.PixelHeight, 96, 96, 'Pbgra32'); $t.Render($dv)
  $e = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($t)); $s = [IO.File]::Create($out); $e.Save($s); $s.Dispose()
}
foreach ($n in 'foto-1-tippbereit', 'foto-2-fertig') { & $cover "$root\screenshots\$n.png" "$dst\$n.png" @(@(78, 16, 166, 20), @(62, 230, 155, 18)) }
$old = ''
if ($OldCard) { $old = "$raw\alt.png"; & $cover $OldCard $old @(@(46, 480, 174, 20), @(256, 297, 84, 19), @(0, 0, 2000, 36)) }
if (-not $a.WaitForExit(120000)) { $a.Kill(); 'Theme-Manager: Zeitlimit' }
[void]$b.WaitForExit(20000); [void]$c.WaitForExit(20000)
# Foto des Bayern-Themes (tests\Foto-Start.ps1 mit fcb-live): Reitertitel uebermalen
if ([IO.File]::Exists("$raw\foto-fcb-roh.png")) { & $cover "$raw\foto-fcb-roh.png" "$raw\foto-fcb.png" @(, @(78, 16, 166, 20)) }
pwsh -NoProfile -STA -File "$root\tests\Render-Galerie.ps1" -Src $raw -Dst $dst -OldCard $old
