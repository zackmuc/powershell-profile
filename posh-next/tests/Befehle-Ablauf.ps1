# Wird von Test-Befehle.ps1 ueber ThemeManager.ps1 -ShotScript geladen.
$script:Log = [Collections.Generic.List[string]]::new()
function script:Check([string]$n, [bool]$ok, $info = '') { $Log.Add($(if ($ok) { 'OK     ' } else { 'FEHLER ' }) + $n + $(if ("$info") { "  [$info]" })) }
function script:Click($b) { $b.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent)) }
function script:Pick($t) { $script:Selected = $t; $ui.Cards.SelectedItem = $t.PSObject.BaseObject; Show-Hero; $ui.Cards.ScrollIntoView($t.PSObject.BaseObject) }
function script:Active { if ([IO.File]::Exists($ActiveFile)) { ([IO.File]::ReadAllText($ActiveFile) | ConvertFrom-Json).Name } }
# Es wird kein Fenster gestartet, nur gezaehlt
$script:started = 0
function script:Start-Process { $script:started++ }
function script:Save-Shot([string]$Name) {
  $win.UpdateLayout()
  $b = [Windows.Media.Imaging.RenderTargetBitmap]::new([int]$ui.Root.ActualWidth, [int]$ui.Root.ActualHeight, 96, 96, 'Pbgra32'); $b.Render($ui.Root)
  $e = [Windows.Media.Imaging.JpegBitmapEncoder]::new(); $e.QualityLevel = 80; $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($b))
  $f = [IO.File]::Create([IO.Path]::Combine($Shot, "$Name.jpg")); $e.Save($f); $f.Dispose()
}
$script:idle = { $script:Rendering -eq 0 -and -not $script:Rest.Count -and -not @($jobs).Count }
$script:wait = [Diagnostics.Stopwatch]::new()
$script:later = { if (-not $wait.IsRunning) { $wait.Restart(); return $false }; if ($wait.ElapsedMilliseconds -lt 900) { return $false }; $wait.Reset(); $true }
$script:Step = 0
$script:steps = @(
  { if (-not (& $idle)) { return $false }
    $script:c = $Themes['c0ffeec0ffeec0ff']; $script:n = $Themes.Values | Where-Object Name -eq 'agnoster' | Select-Object -First 1
    Pick $c; $script:before = Active
    Check 'Liste kennzeichnet das Theme' ($c.Badge -eq 'Befehle' -and $n.Badge -ne 'Befehle') $c.Badge
    $row = { $ui.Nav.ItemsSource | Where-Object Id -eq 'cmd' }
    $script:open = @($Themes.Values | Where-Object { -not $_.Removed -and $_.HasCommand -and -not $_.Image }).Count
    Check 'Links steht "Befehle offen" mit allen offenen Themes' ($open -ge 1 -and (& $row).Count -eq $open) "$((& $row).Count) von $open"
    $ui.Nav.SelectedItem = & $row
    $shown = @($ui.Cards.ItemsSource)
    Check 'Darin nur offene Themes mit Befehlen' ($shown.Count -eq $open -and 'mitbefehl' -in $shown.Name -and -not @($shown | Where-Object { -not $_.HasCommand -or $_.Image }).Count) $shown.Count
    $win.UpdateLayout(); Save-Shot 'befehle-offen'
    $ui.Nav.SelectedItem = $ui.Nav.ItemsSource | Where-Object Id -eq 'all'
    $web = @($ui.Nav.ItemsSource | Where-Object Url | ForEach-Object Title)
    Check 'Quellen links alphabetisch' (($web -join '|') -eq (($web | Sort-Object) -join '|')) ($web -join ', ')
    Show-Manage; $m = @($ui.SrcList.ItemsSource | Where-Object CopyVis -eq 'Visible' | ForEach-Object Title); $ui.Manage.Visibility = 'Collapsed'
    Check 'Quellen verwalten alphabetisch' ($m.Count -eq $web.Count -and ($m -join '|') -eq (($m | Sort-Object) -join '|'))
    Pick $c
    Click $ui.BtnAllow
    Check 'Vorschau fragt erst nach und fuehrt nichts aus' (-not $c.Image -and $ui.BtnAllow.Content -eq 'Wirklich ausführen?' -and $ui.CmdWarn.Text -match 'echo hallo' -and -not @($jobs).Count) "$($ui.BtnAllow.Content)"
    Click $ui.BtnAllow
    Check 'Hastiger Doppelklick erzeugt keine Vorschau' (-not @($jobs).Count -and -not $c.Image)
    $true }
  { if (-not (& $later)) { return $false }; Click $ui.BtnAllow; $true }
  { if (-not (& $idle)) { return $false }
    Check 'Nach der Bestaetigung entsteht die Vorschau' ([bool]$c.Image) $c.Error
    $left = ($ui.Nav.ItemsSource | Where-Object Id -eq 'cmd').Count
    Check 'Freigegebenes Theme zaehlt nicht mehr als offen' ([int]$left -eq $open - 1) "$left statt $($open - 1)"
    Pick $c
    Check 'Vorher keine Rueckfrage' ($ui.CmdWarn.Visibility -eq 'Collapsed' -and $ui.ApplyText.Text -eq 'Anwenden')
    Click $ui.BtnApply
    Check 'Erster Klick fragt nach und aktiviert nicht' ((Active) -eq $before -and $ui.ApplyText.Text -eq 'Wirklich anwenden?') $ui.ApplyText.Text
    Check 'Der Befehl wird angezeigt' ($ui.CmdWarn.Visibility -eq 'Visible' -and $ui.CmdWarn.Text -match 'cmd echo hallo') $ui.CmdWarn.Text
    Click $ui.BtnApply
    Check 'Hastiger Doppelklick zaehlt nicht' ((Active) -eq $before)
    $true }
  { if (-not (& $later)) { return $false }
    Click $ui.BtnApply
    Check 'Zweiter Klick aktiviert' ((Active) -eq 'mitbefehl') (Active)
    Check 'Danach wieder normal beschriftet' ($ui.ApplyText.Text -eq 'Anwenden' -and $ui.CmdWarn.Visibility -eq 'Collapsed')
    Pick $n; Click $ui.BtnApply
    Check 'Theme ohne Befehl: ein Klick genuegt' ((Active) -eq $n.Name -and $ui.CmdWarn.Visibility -eq 'Collapsed') (Active)
    Pick $c; Click $ui.BtnApply; Pick $n; Pick $c
    Check 'Anderes Theme waehlen hebt die Rueckfrage auf' ($ui.ApplyText.Text -eq 'Anwenden' -and $ui.CmdWarn.Visibility -eq 'Collapsed')
    Test-ThemeInTerminal $false
    Check 'Doppelklick auf die Karte fragt nur' ($started -eq 0 -and $ui.TryText.Text -eq 'Wirklich testen?') "$started"
    $true }
  { if (-not (& $later)) { return $false }
    Test-ThemeInTerminal $false
    Check 'Zweiter Doppelklick startet auch nichts' ($started -eq 0)
    $true }
  { if (-not (& $later)) { return $false }
    Click $ui.BtnTry
    Check 'Knopf bestaetigt das Testen' ($started -eq 1 -and $ui.TryText.Text -eq 'Im Terminal testen') "$started"
    Pick $n; Click $ui.BtnTry
    Check 'Theme ohne Befehl wird sofort getestet' ($started -eq 2) "$started"
    $f = $Themes.Values | Where-Object Name -eq 'fcb' | Select-Object -First 1
    if ($f) {
      $ui.Search.Text = 'fcb'; Pick $f; $script:before = Active; Click $ui.BtnApply
      Check 'Dein Theme »fcb« fragt nach und zeigt die Adresse' ((Active) -eq $before -and $ui.CmdWarn.Text -match 'openligadb') $f.Name
      $win.UpdateLayout(); Save-Shot 'befehle'
    } else { $Log.Add('       Theme fcb nicht in der Sammlung, nicht geprueft') }
    $ui.Search.Text = ''; Set-Language 'en'; Pick $c; Click $ui.BtnApply; $win.UpdateLayout()
    Check 'Englisch' ($ui.ApplyText.Text -eq 'Really apply?' -and $ui.CmdWarn.Text -match '^This theme') $ui.ApplyText.Text
    $true }
)
$script:shotTimer = [Windows.Threading.DispatcherTimer]::new(); $shotTimer.Interval = '0:0:0.3'
$shotTimer.Add_Tick({
    try { if ($script:Step -lt $steps.Count -and (& $steps[$script:Step] | Select-Object -Last 1)) { $script:Step++ } }
    catch { $Log.Add("FEHLER Schritt $($script:Step): $_ $($_.ScriptStackTrace)"); $script:Step = 99 }
    if ($script:Step -ge $steps.Count) { $shotTimer.Stop(); [IO.File]::WriteAllLines([IO.Path]::Combine($Shot, 'log.txt'), $Log); $win.Close() }
  })
$shotTimer.Start()
