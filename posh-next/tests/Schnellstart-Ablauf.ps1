# Wird von Test-Schnellstart.ps1 ueber ThemeManager.ps1 -ShotScript geladen.
$script:Log = [Collections.Generic.List[string]]::new()
function script:Check([string]$n, [bool]$ok, $info = '') { $Log.Add($(if ($ok) { 'OK     ' } else { 'FEHLER ' }) + $n + $(if ("$info") { "  [$info]" })) }
function script:Pick($t) { $script:Selected = $t; $ui.Cards.SelectedItem = $t.PSObject.BaseObject; Show-Hero }
$script:idle = { $script:Rendering -eq 0 -and -not $script:Rest.Count -and -not @($jobs).Count }
$script:kept = { @($Themes.Values | Where-Object { -not $_.Removed }) }
$script:Step = 0
# Sofort beim Start: Liste neu aufbauen, waehrend die Karten noch nach und nach kommen
if ($env:POSHNEXT_LAUF -eq '2') { $script:early = $script:Rest.Count; $ui.Search.Text = 'a'; $ui.Search.Text = '' }
$script:steps = switch ($env:POSHNEXT_LAUF) {
  '1' { @(
    { if (-not (& $idle)) { return $false }
      $pics = @(& $kept | Where-Object Image)
      $files = [IO.Directory]::GetFiles($PreviewDir, '*.card.png').Count
      Check 'Erster Start speichert die Kartenbilder' ($files -ge $pics.Count -and $pics.Count -gt 100) "$files Dateien, $($pics.Count) Themes mit Bild"
      Check 'Alle Karten sind eingehaengt' ($ui.Cards.Items.Count -eq (& $kept).Count) "$($ui.Cards.Items.Count) von $((& $kept).Count)"
      $ui.Search.Text = 'python'; [IO.File]::WriteAllText("$Shot\suche.txt", "$($ui.Cards.Items.Count)"); $ui.Search.Text = ''
      $true }) }
  '2' { @(
    { if (-not (& $idle)) { return $false }; $win.UpdateLayout()
      Check 'Liste waehrend des Nachladens neu aufgebaut' ($script:early -gt 0 -and $ui.Cards.Items.Count -eq (& $kept).Count) "noch offen beim Start: $($script:early)"
      $open = @(& $kept | Where-Object { -not $_.Done }); Check 'Danach hat trotzdem jedes Theme seine Vorschau' (-not $open.Count) "$($open.Count) offen"
      $fromCache = @(& $kept | Where-Object { $_.Image -is [Windows.Media.Imaging.BitmapSource] })
      Check 'Bilder kommen aus dem Speicher' ($fromCache.Count -gt 100) "$($fromCache.Count) von $((& $kept).Count)"
      $want = [int][IO.File]::ReadAllText("$Shot\suche.txt"); $ui.Search.Text = 'python'
      Check 'Suche nach Segment findet dasselbe' ($ui.Cards.Items.Count -eq $want -and $want -gt 0) "$($ui.Cards.Items.Count) / $want"
      $ui.Search.Text = ''
      $script:pick = & $kept | Where-Object { $_.Image -is [Windows.Media.Imaging.BitmapSource] -and $_.Url -ne $script:ActiveUrl -and $_.Url -notmatch '^mitgeliefert' } | Select-Object -First 1
      Pick $pick; $true }
    { if (-not (& $idle)) { return $false }; $win.UpdateLayout()
      Check 'Grosse Vorschau wird als Vektorbild nachgeladen' ($pick.Vector -is [Windows.Media.DrawingImage] -and [object]::ReferenceEquals($ui.HeroImg.Source, $pick.Vector)) $pick.Name
      Check 'Farben und Autor vorhanden' ($pick.Colors.Count -gt 0 -and $ui.HeroColors.Items.Count -gt 0 -and $pick.File) "$($pick.Colors.Count) Farben"
      [IO.File]::WriteAllText("$Shot\geaendert.txt", $pick.Id)
      $true }) }
  '3' { @(
    { if (-not (& $idle)) { return $false }
      $t = $Themes[[IO.File]::ReadAllText("$Shot\geaendert.txt")]
      Check 'Geaendertes Theme wird neu gezeichnet' ($t.Image -is [Windows.Media.DrawingImage]) "$($t.Name): $($t.Image.GetType().Name)"
      Check 'Die anderen kommen weiter aus dem Speicher' (@(& $kept | Where-Object { $_.Image -is [Windows.Media.Imaging.BitmapSource] }).Count -gt 100)
      $t = & $kept | Where-Object { $_.Url -ne $script:ActiveUrl -and $_.Url -notmatch '^mitgeliefert' -and $_.Image } | Select-Object -First 1
      $id = $t.Id; [void](Hide-Theme $id); Clear-Theme $id
      Check 'Endgueltig Geloeschtes nimmt seine Bilder mit' (-not [IO.Directory]::GetFiles($PreviewDir, "$id.*").Count)
      $true }) }
}
$script:shotTimer = [Windows.Threading.DispatcherTimer]::new(); $shotTimer.Interval = '0:0:0.4'
$shotTimer.Add_Tick({
    try { if ($script:Step -lt $steps.Count -and (& $steps[$script:Step] | Select-Object -Last 1)) { $script:Step++ } }
    catch { $Log.Add("FEHLER Schritt $($script:Step): $_ $($_.ScriptStackTrace)"); $script:Step = 99 }
    if ($script:Step -ge @($steps).Count) { $shotTimer.Stop(); [IO.File]::WriteAllLines([IO.Path]::Combine($Shot, "log$env:POSHNEXT_LAUF.txt"), $Log); $win.Close() }
  })
$shotTimer.Start()
