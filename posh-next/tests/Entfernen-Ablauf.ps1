# Wird von Test-Entfernen.ps1 ueber ThemeManager.ps1 -ShotScript geladen: entfernt und holt Themes ueber die Oberflaeche zurueck.
$script:Log = [Collections.Generic.List[string]]::new()
function script:Check([string]$n, [bool]$ok, $info = '') { $Log.Add($(if ($ok) { 'OK     ' } else { 'FEHLER ' }) + $n + $(if ("$info") { "  [$info]" })) }
function script:Save-Shot([string]$Name) {
  $win.UpdateLayout(); $s = 1.5
  $b = [Windows.Media.Imaging.RenderTargetBitmap]::new([int]($ui.Root.ActualWidth * $s), [int]($ui.Root.ActualHeight * $s), 96 * $s, 96 * $s, 'Pbgra32'); $b.Render($ui.Root)
  $e = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($b))
  $f = [IO.File]::Create([IO.Path]::Combine($Shot, "$Name.png")); $e.Save($f); $f.Dispose()
}
function script:Click($b) { $b.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent)) }
function script:ByName([string]$n) { $Themes.Values | Where-Object Name -eq $n | Select-Object -First 1 }
function script:Pick($t) { $script:Selected = $t; $ui.Cards.SelectedItem = $t.PSObject.BaseObject; Show-Hero; $ui.Cards.ScrollIntoView($t.PSObject.BaseObject) }
function script:InList($t) { [bool](@($ui.Cards.ItemsSource | Where-Object Id -eq $t.Id).Count) }
function script:Row([string]$id) { $ui.Nav.ItemsSource | Where-Object Id -eq $id }
function script:Go([string]$id) { $ui.Nav.SelectedItem = Row $id }
function script:Saved($t) { [bool](([IO.File]::ReadAllText($LibFile) | ConvertFrom-Json).Themes | Where-Object Id -eq $t.Id).Removed }
function script:Find-Button($v, [string]$tag, [string]$id) {
  if ($v -is [Windows.Controls.Button] -and $v.Tag -eq $tag -and $v.DataContext.Id -eq $id) { return $v }
  for ($i = 0; $i -lt [Windows.Media.VisualTreeHelper]::GetChildrenCount($v); $i++) { $r = Find-Button ([Windows.Media.VisualTreeHelper]::GetChild($v, $i)) $tag $id; if ($r) { return $r } }
}
$script:idle = { $script:Rendering -eq 0 -and $script:ScanLeft -le 0 -and -not @($Checks.Values | Where-Object { $_.State -eq 'laeuft' }).Count }
$script:Step = 0
$script:steps = if ($env:POSHNEXT_LAUF -eq '3') { @(
    { if (-not (& $idle)) { return $false }
      Check 'Neustart: gbsfull bleibt geloescht' (-not (ByName 'gbsfull') -and $Deleted.Count -ge 1) "$($Deleted.Count) geloescht"
      $true }) }
elseif ($env:POSHNEXT_LAUF -eq '2') { @(
    { if (-not (& $idle)) { return $false }; $win.UpdateLayout()
      $g = ByName 'gbsfull'
      Check 'Neustart: gbsfull bleibt entfernt' ($g.Removed -and -not (InList $g))
      Check 'Neustart: links steht »Entfernt«' ([bool](Row 'removed')) (Row 'removed').Count
      Set-Language 'en'; $win.UpdateLayout()
      Go 'removed'; Pick $g
      Check 'Englisch: Ansicht und Knopf' ((Row 'removed').Title -eq 'Removed' -and $ui.BtnRestore.Content.Text -eq 'Restore') "$((Row 'removed').Title) / $($ui.BtnRestore.Content.Text)"
      $script:gid = $g.Id; $nr = (Row 'removed').Count
      Check 'Knopf zum endgueltigen Loeschen sichtbar' ($ui.BtnPurge.Visibility -eq 'Visible') $ui.PurgeText.Text
      Click $ui.BtnPurge
      Check 'Erster Klick fragt nur nach' ($Themes.Contains($gid) -and $ui.PurgeText.Text -eq 'Really delete?') $ui.PurgeText.Text
      Save-Shot 'entfernen-5-loeschen'
      $other = $ui.Cards.ItemsSource | Where-Object Id -ne $gid | Select-Object -First 1
      Pick $Themes[$other.Id]; Pick $g
      Check 'Anderes Theme waehlen hebt die Rueckfrage auf' ($ui.PurgeText.Text -eq 'Delete permanently')
      Click $ui.BtnPurge; Click $ui.BtnPurge
      Check 'Zweiter Klick loescht' (-not $Themes.Contains($gid) -and (Row 'removed').Count -eq $nr - 1) "$nr -> $((Row 'removed').Count)"
      $j = [IO.File]::ReadAllText($LibFile) | ConvertFrom-Json
      Check 'Loeschung gespeichert' ($gid -in $j.Deleted -and $gid -notin $j.Themes.Id)
      Check 'Zwischenspeicher geloescht' (-not [IO.Directory]::GetFiles($ThemeDir, "$gid.omp.*").Count -and -not [IO.File]::Exists("$PreviewDir\$gid.svg"))
      foreach ($t in @($ui.Cards.ItemsSource)) { Restore-Theme $Themes[$t.Id] }
      Check 'Alles zurueckgeholt: Ansicht »Entfernt« verschwindet' (-not (Row 'removed') -and $script:NavId -eq 'all' -and $ui.Cards.Items.Count -eq $Themes.Count) "$($ui.Cards.Items.Count) von $($Themes.Count)"
      $own = $Themes.Values | Where-Object { 'own' -in $_.Src -and $_.Url -ne $script:ActiveUrl } | Select-Object -First 1
      if ($own) { [void](Hide-Theme $own.Id); Go 'removed'; Pick $own; Check 'Mitgeliefertes Theme: kein endgueltiges Loeschen' ($ui.BtnPurge.Visibility -eq 'Collapsed'); Restore-Theme $own }
      # Ein Theme aus einer Quelle mit Adresse endgueltig loeschen: Suchen darf es nicht zurueckbringen
      $script:src = $Sources.Values | Where-Object Title -eq 'oh-my-posh (offiziell)' | Select-Object -First 1
      $o = $Themes.Values | Where-Object { $src.Id -in $_.Src -and @($_.Src).Count -eq 1 -and -not $_.Fav -and $_.Url -ne $script:ActiveUrl } | Select-Object -First 1
      $script:oid = $o.Id; [void](Hide-Theme $oid); Go 'removed'; Pick $o; Click $ui.BtnPurge; Click $ui.BtnPurge
      Check 'Theme der Quelle geloescht' (-not $Themes.Contains($oid)) $o.Name
      Search-AllSources; $true }
    { if (-not (& $idle)) { return $false }
      Check 'Suchen bringt Geloeschtes nicht zurueck' (-not $Themes.Contains($oid))
      Click $ui.BtnAdd; $ui.SrcUrl.Text = $src.Url; Click $ui.BtnFind; $true }
    { if (-not $ui.BtnFind.IsEnabled) { return $false }
      $row = $ui.FoundList.ItemsSource | Where-Object { $_.Theme.Id -eq $oid }
      Check 'Trefferliste: als geloescht markiert und nicht angehakt' ($row.Note -eq 'deleted' -and -not $row.Use) "$($row.Note)"
      $row.Use = $true; Import-Found
      Check 'Ausdruecklich uebernehmen holt es wieder' ($Themes.Contains($oid) -and -not $Deleted.Contains($oid))
      $true }) }
else { @(
    { if (-not (& $idle)) { return $false }; $win.UpdateLayout()
      $script:g = ByName 'gbsfull'; if (-not $g) { throw 'gbsfull ist nicht in der Sammlung' }
      $script:all0 = (Row 'all').Count; $script:mine0 = (Row 'mine').Count
      Check 'Am Anfang keine Ansicht »Entfernt«' (-not (Row 'removed'))
      $ui.Search.Text = 'gbs'; Pick $g; $win.UpdateLayout()
      Check 'Totes Theme ist markiert' ($g.Status -match 'gibt es nicht mehr') $g.Status
      Check 'Papierkorb sichtbar' ($ui.BtnRemove.Visibility -eq 'Visible' -and $ui.BtnRestore.Visibility -eq 'Collapsed')
      Save-Shot 'entfernen-1-vorher'
      Click $ui.BtnRemove; $true }
    { $win.UpdateLayout()
      Check 'Entfernt: nicht mehr in der Liste' ($g.Removed -and -not (InList $g))
      Check 'Zaehler sinken um eins' ((Row 'all').Count -eq $all0 - 1 -and (Row 'mine').Count -eq $mine0 - 1) "$all0 -> $((Row 'all').Count)"
      Check 'Ansicht »Entfernt« erscheint' ((Row 'removed').Count -eq 1)
      Check 'Nachbar ist ausgewaehlt' ($script:Selected.Id -ne $g.Id -and $ui.Cards.SelectedIndex -ge 0) $script:Selected.Name
      Check 'In der Sammlung gespeichert' (Saved $g)
      Save-Shot 'entfernen-2-nachher'
      $ui.Search.Text = ''; Show-Manage; Start-SourceCheck 'mine'; $true }
    { if (-not (& $idle)) { return $false }; $win.UpdateLayout()
      $script:dead = @(Get-DeadThemes 'mine')   # Kennungen
      $Log.Add("       Pruefung: $($Checks['mine'].Text)")
      Check 'Pruefung findet fehlende Themes' ($dead.Count -ge 1) "$($dead.Count)"
      Check 'Schon Entferntes wird nicht mehr gemeldet' ($g.Id -notin $Checks['mine'].GoneIds)
      $b = Find-Button $ui.Manage 'gone' 'mine'
      Check 'Knopf »fehlende entfernen« sichtbar' ($b -and $b.Visibility -eq 'Visible') $b.Content
      Save-Shot 'entfernen-3-quellen'
      if ($b) { Click $b }; $true }
    { $win.UpdateLayout()
      Check 'Alle fehlenden sind entfernt' (-not @($dead | Where-Object { -not $Themes[$_].Removed }).Count) (@($dead | ForEach-Object { $Themes[$_].Name }) -join ', ')
      $b = Find-Button $ui.Manage 'gone' 'mine'
      Check 'Knopf ist danach weg' (-not $b -or $b.Visibility -ne 'Visible')
      $Log.Add("       Zeile: $($SrcRows['mine'].CountText), $($SrcRows['mine'].Status)")
      Check 'Zeile zeigt neue Anzahl' ($SrcRows['mine'].CountText -eq "$($mine0 - 1 - $dead.Count) Themes") $SrcRows['mine'].CountText
      $ui.Manage.Visibility = 'Collapsed'; Go 'all'; Go 'removed'; $win.UpdateLayout()
      Check 'Beim Wechsel auf »Entfernt« steht oben ein entferntes Theme' ($script:Selected.Removed -and $ui.BtnApply.Visibility -eq 'Collapsed') $script:Selected.Name
      Go 'all'; Check 'Zurueck in »Alle« steht oben kein entferntes' (-not $script:Selected.Removed) $script:Selected.Name
      Go 'fav'; Check 'Leere Ansicht: oben steht kein Theme' ($ui.Cards.Items.Count -or $ui.Hero.Visibility -eq 'Collapsed') "$($ui.Cards.Items.Count) / $($ui.Hero.Visibility)"
      Go 'all'; Check 'Danach ist der obere Bereich wieder da' ($ui.Hero.Visibility -eq 'Visible')
      Go 'removed'; Pick $g; $win.UpdateLayout()
      Check 'Unter »Entfernt«: nur Wiederherstellen' ($ui.BtnRestore.Visibility -eq 'Visible' -and $ui.BtnApply.Visibility -eq 'Collapsed' -and $ui.BtnRemove.Visibility -eq 'Collapsed')
      $true }
    { if (-not (& $idle)) { return $false }; $win.UpdateLayout(); Save-Shot 'entfernen-4-entfernt'
      Click $ui.BtnRestore
      Check 'Wiederherstellen holt es zurueck' (-not $g.Removed -and -not (InList $g) -and -not (Saved $g))
      Go 'mine'; Check 'Danach wieder in der Sammlung' (InList $g)
      [void](Hide-Theme $g.Id)
      Go 'all'
      $a = $Themes.Values | Where-Object Url -eq $script:ActiveUrl | Select-Object -First 1
      if ($a) { Pick $a; Click $ui.BtnRemove; Check 'Aktives Theme bleibt' (-not $a.Removed) "$($a.Name): $($ui.ToastText.Text)" } else { $Log.Add('       Aktives Theme steht nicht in der Sammlung, nicht geprueft') }
      # Entf-Taste auf einer Karte
      $t = $ui.Cards.Items | Where-Object Url -ne $script:ActiveUrl | Select-Object -First 1; $t = $Themes[$t.Id]; Pick $t; $win.Activate(); $win.UpdateLayout()
      $c = $ui.Cards.ItemContainerGenerator.ContainerFromItem($t.PSObject.BaseObject); if ($c) { [void]$c.Focus() }
      if ($ui.Cards.IsKeyboardFocusWithin) {
        $k = [Windows.Input.KeyEventArgs]::new([Windows.Input.Keyboard]::PrimaryDevice, [Windows.PresentationSource]::FromVisual($win), 0, [Windows.Input.Key]::Delete); $k.RoutedEvent = [Windows.Input.Keyboard]::PreviewKeyDownEvent; $c.RaiseEvent($k)
        Check 'Entf-Taste entfernt die gewaehlte Karte' $t.Removed $t.Name
        Restore-Theme $t
      } else { $Log.Add('       Entf-Taste nicht geprueft (Fenster hatte keinen Tastaturfokus)') }
      # Ein Theme aus einer Quelle mit Adresse: Suchen darf es nicht zurueckbringen
      $script:src = $Sources.Values | Where-Object Title -eq 'oh-my-posh (offiziell)' | Select-Object -First 1
      $script:o = $Themes.Values | Where-Object { $src.Id -in $_.Src -and @($_.Src).Count -eq 1 -and -not $_.Fav -and $_.Url -ne $script:ActiveUrl } | Select-Object -First 1
      [void](Hide-Theme $o.Id)
      Search-AllSources; $true }
    { if (-not (& $idle)) { return $false }
      Check 'Nach neuen Themes suchen bringt es nicht zurueck' ($o.Removed) $o.Name
      Click $ui.BtnAdd; $ui.SrcUrl.Text = $src.Url; Click $ui.BtnFind; $true }
    { if (-not $ui.BtnFind.IsEnabled) { return $false }; $win.UpdateLayout()
      $row = $ui.FoundList.ItemsSource | Where-Object { $_.Theme.Id -eq $o.Id }
      Check 'Trefferliste: als entfernt markiert und nicht angehakt' ($row.Note -eq 'entfernt' -and -not $row.Use) "$($row.Note)"
      Import-Found
      Check 'Uebernehmen ohne Haken laesst es entfernt' ($o.Removed)
      Click $ui.BtnAdd; $ui.SrcUrl.Text = $src.Url; Click $ui.BtnFind; $true }
    { if (-not $ui.BtnFind.IsEnabled) { return $false }
      ($ui.FoundList.ItemsSource | Where-Object { $_.Theme.Id -eq $o.Id }).Use = $true
      Import-Found
      Check 'Mit Haken uebernommen: wieder da' (-not $o.Removed -and -not (Saved $o))
      $true }
  ) }
$script:shotTimer = [Windows.Threading.DispatcherTimer]::new(); $shotTimer.Interval = '0:0:0.4'
$shotTimer.Add_Tick({
    try { if ($script:Step -lt $steps.Count -and (& $steps[$script:Step] | Select-Object -Last 1)) { $script:Step++ } }
    catch { $inner = $_.Exception.InnerException.ErrorRecord.ScriptStackTrace; $Log.Add("FEHLER Schritt $($script:Step): $_ $($_.ScriptStackTrace) $inner"); $script:Step = 99 }
    if ($script:Step -ge $steps.Count) { $shotTimer.Stop(); [IO.File]::WriteAllLines([IO.Path]::Combine($Shot, "log$env:POSHNEXT_LAUF.txt"), $Log); $win.Close() }
  })
$shotTimer.Start()
