# Wird von Test-Quellen.ps1 ueber ThemeManager.ps1 -ShotScript geladen: klickt die Quellenverwaltung durch.
$script:Log = [Collections.Generic.List[string]]::new()
function script:Check([string]$n, [bool]$ok, $info = '') { $Log.Add($(if ($ok) { 'OK     ' } else { 'FEHLER ' }) + $n + $(if ("$info") { "  [$info]" })) }
function script:Save-Shot([string]$Name) {
  $win.UpdateLayout(); $s = 1.5
  $b = [Windows.Media.Imaging.RenderTargetBitmap]::new([int]($ui.Root.ActualWidth * $s), [int]($ui.Root.ActualHeight * $s), 96 * $s, 96 * $s, 'Pbgra32'); $b.Render($ui.Root)
  $e = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($b))
  $f = [IO.File]::Create([IO.Path]::Combine($Shot, "$Name.png")); $e.Save($f); $f.Dispose()
}
function script:Click($b) { $b.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent)) }
# Sucht den echten Knopf in der Zeile einer Quelle
function script:Find-Button($v, [string]$Id, [string]$Tag) {
  for ($i = 0; $i -lt [Windows.Media.VisualTreeHelper]::GetChildrenCount($v); $i++) {
    $k = [Windows.Media.VisualTreeHelper]::GetChild($v, $i)
    if ($k -is [Windows.Controls.Button] -and $k.Tag -eq $Tag -and $k.DataContext.Id -eq $Id) { return $k }
    $x = Find-Button $k $Id $Tag; if ($x) { return $x }
  }
}
$script:idle = { $script:Rendering -eq 0 -and -not @($Checks.Values | Where-Object { $_.State -eq 'laeuft' }).Count }
$script:read = { [IO.File]::ReadAllText($LibFile) | ConvertFrom-Json }
$script:Step = 0
$script:steps = if ($env:POSHNEXT_LAUF -eq '2') { @(
    { if (-not (& $idle)) { return $false }
      Check 'Neustart: entfernte Quelle bleibt weg' (-not $Sources.Contains('off'))
      Check 'Neustart: Favorit bleibt' ([bool]($Themes.Values | Where-Object Name -eq 'atomic').Fav)
      Check 'Neustart: aktives Theme bleibt' (@($Themes.Values | Where-Object Name -eq 'night-owl').Count -eq 1)
      Set-Fav ($Themes.Values | Where-Object Name -eq 'atomic') $false; Save-Library; $true }) }
elseif ($env:POSHNEXT_LAUF -eq '3') { @(
    { if (-not (& $idle)) { return $false }
      Check 'Kein Favorit mehr: Theme ohne Quelle faellt beim Start weg' (-not @($Themes.Values | Where-Object Name -eq 'atomic').Count)
      Check 'Aktives Theme ohne Quelle bleibt trotzdem' (@($Themes.Values | Where-Object Name -eq 'night-owl').Count -eq 1); $true }) }
else { @(
    { if (-not (& $idle)) { return $false }; $script:before = [IO.File]::ReadAllText($LibFile); $script:total = $Themes.Count
      $script:copied = ''; function script:Copy-Text($t) { $script:copied = $t }
      $win.UpdateLayout(); Click (Find-Button $ui.Nav 'off' 'copy'); Check 'Adresse links kopierbar' ($script:copied -eq $Sources['off'].Url) $script:copied
      Click $ui.BtnManage; Check 'Fenster offen, eine Zeile je Quelle' ($ui.Manage.Visibility -eq 'Visible' -and $ui.SrcList.Items.Count -eq $Sources.Count) $ui.SrcList.Items.Count
      $script:copied = ''; $win.UpdateLayout(); Click (Find-Button $ui.SrcList 'off' 'copy'); Check 'Adresse in der Verwaltung kopierbar' ($script:copied -eq $Sources['off'].Url) $script:copied; $true }
    { Check 'Meine Sammlung hat keinen Entfernen-Knopf' ((Find-Button $ui.SrcList 'mine' 'rm').Visibility -ne 'Visible')
      Click $ui.BtnCheckAll; Check 'Waehrend der Pruefung gesperrt' (-not $ui.BtnCheckAll.IsEnabled -and -not (Find-Button $ui.SrcList 'off' 'check').IsEnabled); $true }
    { if (-not (& $idle)) { return $false }
      foreach ($c in $Checks.Values) { $Log.Add("       $($Sources[$c.Id].Title): $($c.State) - $($c.Text)") }
      Check 'Sammlung mit totem Link: Warnung mit Namen' ($Checks['mine'].State -eq 'warnung' -and $Checks['mine'].Gone -contains 'gibt-es-nicht')
      Check 'Offizielles Repo: ok und unbekannte gezaehlt' ($Checks['off'].State -eq 'ok' -and $Checks['off'].New -eq 1) $Checks['off'].New
      Check 'Totes Repo: Fehler' ($Checks['tot'].State -eq 'fehler' -and $Checks['tot'].Text -match 'gibt es nichts')
      Check 'Unbekannter Rechner: Fehler' ($Checks['host'].State -eq 'fehler')
      Check 'Totes Einzel-Theme: Fehler' ($Checks['einzeltot'].State -eq 'fehler')
      Check 'Lebendes Einzel-Theme: ok' ($Checks['einzel'].State -eq 'ok')
      Check 'Pruefen aendert nichts' ([IO.File]::ReadAllText($LibFile) -eq $before -and $Themes.Count -eq $total)
      Check 'Knopf wieder frei' $ui.BtnCheckAll.IsEnabled; $true }
    { Save-Shot 'quellen-geprueft'; Click (Find-Button $ui.SrcList 'off' 'rm'); $true }
    { Check 'Rueckfrage nennt die Folgen' ($SrcRows['off'].AskVis -eq 'Visible' -and $SrcRows['off'].AskText -match 'bleiben') $SrcRows['off'].AskText
      Save-Shot 'quellen-rueckfrage'; Click (Find-Button $ui.SrcList 'off' 'no'); $true }
    { Check 'Behalten entfernt nichts' ($Sources.Contains('off') -and $Themes.Count -eq $total -and $SrcRows['off'].AskVis -eq 'Collapsed')
      $script:NavId = 'off'; Update-Nav; Update-Cards; $script:Selected = $Themes.Values | Where-Object Name -eq 'agnoster' | Select-Object -First 1; Show-Hero
      Click (Find-Button $ui.SrcList 'off' 'rm'); $true }
    { # Entfernen, waehrend Suche und Pruefung noch laufen: die Themes duerfen nicht zurueckkommen
      Search-AllSources; Start-SourceCheck 'off'; Click (Find-Button $ui.SrcList 'off' 'yes'); $true }
    { if ($script:ScanLeft -gt 0 -or -not (& $idle)) { return $false }
      Check 'Quelle weg, auch nach laufender Suche' (-not $Sources.Contains('off') -and -not $Checks.Contains('off'))
      Check 'Nur Favorit und aktives Theme behalten' ((@($Themes.Values | Where-Object { -not @($_.Src | Where-Object { $_ }).Count } | ForEach-Object Name | Sort-Object) -join ',') -eq 'atomic,night-owl')
      Check 'Theme aus zwei Quellen bleibt in der anderen' (($Themes.Values | Where-Object Name -eq 'amro').Src -join ',' -eq 'mine')
      Check 'Ansicht springt auf Alle, Auswahl gueltig' ($script:NavId -eq 'all' -and $script:Selected -and $Themes.Contains($script:Selected.Id)) $script:Selected.Name
      $l = & $read; Check 'Gespeichert' (-not ($l.Sources.Id -contains 'off') -and $l.Themes.Count -eq $Themes.Count) $l.Themes.Count
      Click $ui.BtnManageClose; Check 'Fertig schliesst' ($ui.Manage.Visibility -eq 'Collapsed'); $true }
  ) }
$script:shotTimer = [Windows.Threading.DispatcherTimer]::new(); $shotTimer.Interval = '0:0:0.3'
$shotTimer.Add_Tick({
    try { if ($script:Step -lt $steps.Count -and (& $steps[$script:Step] | Select-Object -Last 1)) { $script:Step++ } }
    catch { $Log.Add("FEHLER Schritt $($script:Step): $_ $($_.ScriptStackTrace)"); $script:Step = 99 }
    if ($script:Step -ge $steps.Count) { $shotTimer.Stop(); [IO.File]::WriteAllLines([IO.Path]::Combine($Shot, "log$env:POSHNEXT_LAUF.txt"), $Log); $win.Close() }
  })
$shotTimer.Start()
