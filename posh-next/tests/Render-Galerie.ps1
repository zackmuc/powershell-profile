# Baut aus den Screenshots beschriftete Hochformat-Bilder fuers Handy (screenshots\handy).
param([string]$OldCard = '', [string]$Src = "$PSScriptRoot\..\screenshots", [string]$Dst = '')
Add-Type -AssemblyName PresentationCore, PresentationFramework, WindowsBase
$src = [IO.Path]::GetFullPath($Src); if (-not $Dst) { $Dst = "$src\handy" }; [void][IO.Directory]::CreateDirectory($dst)
$W = 1440.0; $pad = 56.0; $inner = $W - 2 * $pad
$inv = [Globalization.CultureInfo]::GetCultureInfo('de-DE')
$brush = { param($h) [Windows.Media.SolidColorBrush]::new([Windows.Media.ColorConverter]::ConvertFromString($h)) }
$load = { param($p) $b = [Windows.Media.Imaging.BitmapImage]::new(); $b.BeginInit(); $b.CacheOption = 'OnLoad'; $b.UriSource = [Uri]::new($p); $b.EndInit(); $b }
$text = {
  param($t, $size, $col, $weight)
  $f = [Windows.Media.FormattedText]::new($t, $inv, 'LeftToRight', [Windows.Media.Typeface]::new([Windows.Media.FontFamily]::new('Segoe UI Variable Display, Segoe UI'), 'Normal', $weight, 'Normal'), $size, (& $brush $col), $null, 'Ideal', 1.0)
  $f.MaxTextWidth = $inner; $f.LineHeight = $size * 1.35; $f
}
# Teile: @{T=Titel} @{D=Text} @{L=Zwischentitel} @{I=Bild; C=Ausschnitt x,y,b,h}
function New-Page([string]$Name, [object[]]$Parts) {
  $y = 60.0; $ops = [Collections.Generic.List[object]]::new()
  foreach ($p in $Parts) {
    if ($p.I) {
      $bmp = & $load $p.I
      if ($p.C) { $bmp = [Windows.Media.Imaging.CroppedBitmap]::new($bmp, [Windows.Int32Rect]::new($p.C[0], $p.C[1], $p.C[2], $p.C[3])) }
      $h = $inner * $bmp.PixelHeight / $bmp.PixelWidth
      $ops.Add(@{ B = $bmp; R = [Windows.Rect]::new($pad, $y, $inner, $h) }); $y += $h + 44
    } else {
      $f = if ($p.T) { & $text $p.T 72 '#FFFFFF' 'SemiBold' } elseif ($p.L) { & $text $p.L 44 '#FF7A8A' 'SemiBold' } else { & $text $p.D 40 '#C9CDD6' 'Normal' }
      $ops.Add(@{ F = $f; Y = $y }); $y += $f.Height + $(if ($p.L) { 14 } else { 30 })
    }
  }
  $H = [Math]::Ceiling($y + 20)
  $dv = [Windows.Media.DrawingVisual]::new(); [Windows.Media.RenderOptions]::SetBitmapScalingMode($dv, 'HighQuality'); $dc = $dv.RenderOpen()
  $dc.DrawRectangle((& $brush '#0E0F12'), $null, [Windows.Rect]::new(0, 0, $W, $H))
  foreach ($o in $ops) {
    if ($o.F) { $dc.DrawText($o.F, [Windows.Point]::new($pad, $o.Y)) }
    else { $dc.PushClip([Windows.Media.RectangleGeometry]::new($o.R, 18, 18)); $dc.DrawImage($o.B, $o.R); $dc.Pop(); $dc.DrawRoundedRectangle($null, [Windows.Media.Pen]::new((& $brush '#3A3E48'), 2), $o.R, 18, 18) }
  }
  $dc.Close()
  $r = [Windows.Media.Imaging.RenderTargetBitmap]::new([int]$W, [int]$H, 96, 96, 'Pbgra32'); $r.Render($dv)
  $e = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($r))
  $s = [IO.File]::Create("$dst\$Name.png"); $e.Save($s); $s.Dispose(); "$Name ${W}x$H"
}
New-Page '1-uebersicht' @(
  @{ T = '1. Übersicht' }
  @{ D = 'Oben steht das gewählte Theme groß, darunter alle Themes als Karten. Links wechselst du zwischen allen Themes, Favoriten und Quellen.' }
  @{ I = "$src\1-uebersicht.png" }
  @{ L = 'Karten aus der Nähe' }
  @{ D = 'Jede Karte zeigt eine echte Vorschau mit Ordner und Git-Zweig. Das Herz merkt ein Theme vor.' }
  @{ I = "$src\1-uebersicht.png"; C = 426, 590, 1110, 760 })
New-Page '2-suche' @(
  @{ T = '2. Suche' }
  @{ D = 'Die Suche findet Name, Autor oder Inhalt. Hier: alle 48 Themes, die Python anzeigen können. Die Knöpfe darunter filtern nach Stil und Zeilenzahl.' }
  @{ I = "$src\2-suche.png" }
  @{ L = 'Das gewählte Theme aus der Nähe' }
  @{ D = 'Name, Autor und Farben auf einen Blick. »Im Terminal testen« öffnet ein eigenes Fenster, »Anwenden« stellt das Theme ein.' }
  @{ I = "$src\2-suche.png"; C = 410, 0, 1130, 530 })
New-Page '3-favoriten' @(
  @{ T = '3. Favoriten' }
  @{ D = 'Deine Lieblinge an einem Ort. In der Mitte dein eigenes fcb-Theme. Die drei Favoriten sind nur Beispiele für das Bild.' }
  @{ I = "$src\3-favoriten.png"; C = 0, 0, 2160, 860 }
  @{ L = 'Aus der Nähe' }
  @{ I = "$src\3-favoriten.png"; C = 426, 526, 1130, 250 })
New-Page '4-quelle-hinzufuegen' @(
  @{ T = '4. Themes automatisch finden' }
  @{ D = 'Du gibst nur die Haupt-Adresse an. Hier dein Link zu den GitHub-Diskussionen: 66 Themes gefunden, alle neu. Du wählst aus, was du übernehmen willst.' }
  @{ I = "$src\4-quelle-hinzufuegen.png"; C = 586, 254, 990, 842 }
  @{ D = 'Es klappt auch mit einem GitHub-Repo, Ordner oder Profil, mit Gists, Webseiten und wie bisher mit einem einzelnen Theme-Link.' })
New-Page '5-hell' @(
  @{ T = '5. Helles Design' }
  @{ D = 'Dieselbe Oberfläche in hell. Beim Start richtet sie sich nach Windows, oben rechts schaltest du um. Neu gefundene Themes sind mit »Neu« markiert.' }
  @{ I = "$src\5-hell.png" }
  @{ L = 'Aus der Nähe' }
  @{ I = "$src\5-hell.png"; C = 426, 590, 1110, 760 })
$start = @(
  @{ T = '6. Begrüßung beim Start' }
  @{ D = 'Der Start zeigt nützliche Angaben statt interner Pfade. Drei Varianten zur Wahl.' })
if ($OldCard) { $start += @{ L = 'Heute' }, @{ I = $OldCard; C = 0, 36, 1330, 470 } }
$start += @{ L = 'A: Dashboard (Standard)' }, @{ D = 'Logo in Rot, Balken für Laufwerk C und Arbeitsspeicher.' }, @{ I = "$src\start-dashboard.png"; C = 0, 0, 1330, 396 },
  @{ L = 'B: Karte' }, @{ D = 'Dezenter Rahmen, gleiche Angaben, etwas flacher.' }, @{ I = "$src\start-karte.png"; C = 0, 0, 1420, 358 },
  @{ L = 'C: Zeile' }, @{ D = 'So knapp wie möglich.' }, @{ I = "$src\start-zeile.png"; C = 0, 0, 1850, 132 }
New-Page '6-startkarte' $start
New-Page '7-updates' @(
  @{ T = '7. Hinweis auf Updates' }
  @{ D = 'Gibt es etwas Neues, erscheint unten im Dashboard eine goldene Zeile. Ist alles aktuell, bleibt sie weg. Installiert wird nichts von selbst.' }
  @{ L = 'Im Terminal Canary' }
  @{ D = 'Echter Stand von heute: Für Canary gibt es 1.27.3571. Die 2 weiteren sind ChatGPT und Clink.' }
  @{ I = "$src\start-dashboard-canary.png"; C = 0, 0, 1600, 430 }
  @{ L = 'Im Intelligent Terminal' }
  @{ D = 'Dieselbe Prüfung, aber ohne Canary-Hinweis. Jede Konsole meldet nur das Terminal, in dem sie läuft.' }
  @{ I = "$src\start-dashboard-intelligent.png"; C = 0, 0, 1600, 430 }
  @{ D = 'Der Befehl »poshupdate« zeigt alte und neue Version und den passenden Befehl zum Kopieren.' })
New-Page '8-poshupdate' @(
  @{ T = '8. Der Befehl poshupdate' }
  @{ D = 'Oben steht deine Shell, auch wenn alles aktuell ist. Darunter kommen andere Programme mit dem Befehl zum Kopieren.' }
  @{ L = 'Im Terminal Canary' }
  @{ I = "$src\start-poshupdate-canary.png"; C = 0, 0, 1700, 590 }
  @{ L = 'Im Intelligent Terminal' }
  @{ I = "$src\start-poshupdate-intelligent.png"; C = 0, 0, 1700, 550 })
New-Page '9-quellen' @(
  @{ T = '9. Quellen prüfen und entfernen' }
  @{ D = 'Unter »Quellen verwalten« siehst du alle Quellen. »Prüfen« schaut nach, ob es sie und ihre Themes noch gibt, und ändert nichts.' }
  @{ I = "$src\9-quellen.png"; C = 510, 251, 1140, 847 }
  @{ L = 'Entfernen mit Rückfrage' }
  @{ D = 'Der Papierkorb zeigt erst, was wegfällt. Favoriten, das aktive Theme und Themes aus anderen Quellen bleiben.' }
  @{ I = "$src\9-quellen-entfernen.png"; C = 510, 251, 1140, 847 })
if ([IO.File]::Exists("$src\fcb-live.png")) {
  New-Page '10-fcb-live' @(
    @{ T = '10. Bayern-Theme mit Spielstand' }
    @{ D = 'Rechts steht das nächste Spiel, in allen Wettbewerben. Während des Spiels wird daraus der aktuelle Spielstand.' }
    if ([IO.File]::Exists("$src\foto-fcb.png")) { @{ L = 'Echtes Foto aus dem Terminal' }; @{ I = "$src\foto-fcb.png"; C = 8, 0, 1232, 290 } }
    @{ L = 'Vor dem Spiel' }; @{ I = "$src\fcb-next.png" }
    @{ L = 'Während des Spiels (Beispiel)' }; @{ D = 'Ein Tor erscheint von selbst, ohne dass du Enter drückst.' }; @{ I = "$src\fcb-live.png" }
    @{ L = 'Nach dem Abpfiff (Beispiel)' }; @{ I = "$src\fcb-done.png" })
}
