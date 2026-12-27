# Wird von Test-Sprache.ps1 ueber ThemeManager.ps1 -ShotScript geladen: schaltet die Sprache um und liest alle sichtbaren Texte.
$script:Log = [Collections.Generic.List[string]]::new()
function script:Check([string]$n, [bool]$ok, $info = '') { $Log.Add($(if ($ok) { 'OK     ' } else { 'FEHLER ' }) + $n + $(if ("$info") { "  [$info]" })) }
function script:Save-Shot([string]$Name) {
  $win.UpdateLayout(); $s = 1.5
  $b = [Windows.Media.Imaging.RenderTargetBitmap]::new([int]($ui.Root.ActualWidth * $s), [int]($ui.Root.ActualHeight * $s), 96 * $s, 96 * $s, 'Pbgra32'); $b.Render($ui.Root)
  $e = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($b))
  $f = [IO.File]::Create([IO.Path]::Combine($Shot, "$Name.png")); $e.Save($f); $f.Dispose()
}
function script:Click($b) { $b.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent)) }
# Alle sichtbaren Texte und Kurzhinweise unterhalb von $v
function script:Get-Texts($v) {
  if ($v -is [Windows.UIElement] -and $v.Visibility -ne 'Visible') { return }
  if ($v -is [Windows.Controls.TextBlock] -and $v.Text) { $v.Text }
  if ($v -is [Windows.FrameworkElement] -and $v.ToolTip -is [string] -and $v.Name -ne 'LangDe') { $v.ToolTip }
  for ($i = 0; $i -lt [Windows.Media.VisualTreeHelper]::GetChildrenCount($v); $i++) { Get-Texts ([Windows.Media.VisualTreeHelper]::GetChild($v, $i)) }
}
$script:German = '[äöüÄÖÜß]|\b(Quelle|Quellen|Alle|Keine|Neu|Suchen|Abbrechen|Anwenden|Favorit|Favoriten|Vorschau|von|mitgeliefert|Behalten|Entfernen|Fertig|Aktives|Einzeilig|Mehrzeilig|Sammlung|Meine|Eigene|offiziell|Diskussionen|nicht|und|noch|gefunden|Erreichbar|Kann)\b'
function script:Left { @(Get-Texts $ui.Root | Where-Object { $_ -cmatch $German } | Select-Object -Unique) }
$script:idle = { $script:Rendering -eq 0 -and $script:ScanLeft -le 0 -and -not @($Checks.Values | Where-Object { $_.State -eq 'laeuft' }).Count }
$script:Step = 0
$script:steps = if ($env:POSHNEXT_LAUF -eq '2') { @(
    { if (-not (& $idle)) { return $false }; $win.UpdateLayout()
      Check 'Neustart: Englisch bleibt gewaehlt' ($script:Lang -eq 'en' -and $ui.LangEn.IsChecked)
      $l = Left; Check 'Neustart: kein deutscher Text' (-not $l.Count) ($l -join ' | '); $true }) }
else { @(
    { if (-not (& $idle)) { return $false }; $win.UpdateLayout()
      Check 'Start ohne Wahl: Sprache wie Windows' ($script:Lang -eq $(if ((Get-UICulture).TwoLetterISOLanguageName -eq 'de') { 'de' } else { 'en' })) $script:Lang
      Set-Language 'de'; $ui.LangDe.IsChecked = $true; $win.UpdateLayout()
      $script:deutsch = @(Get-Texts $ui.Root); Check 'Deutsch zeigt deutsche Texte' ($deutsch -contains 'Anwenden' -and $deutsch -contains 'Alle Themes')
      $ui.LangEn.IsChecked = $true; $true }
    { $win.UpdateLayout(); $t = @(Get-Texts $ui.Root)
      Check 'Klick auf EN schaltet um' ($script:Lang -eq 'en' -and $t -contains 'Apply' -and $t -contains 'All themes' -and $t -contains 'Own themes')
      $l = Left; Check 'Hauptfenster: kein deutscher Text' (-not $l.Count) ($l -join ' | ')
      Check 'Wahl gespeichert' ([IO.File]::ReadAllText($LangFile) -eq 'en')
      Save-Shot 'sprache-en'; Click $ui.BtnManage; $true }
    { Click $ui.BtnCheckAll; $true }
    { if (-not (& $idle)) { return $false }; $win.UpdateLayout()
      foreach ($c in $Checks.Values) { $Log.Add("       $($c.State) - $($c.Text)") }
      $l = Left; Check 'Quellen verwalten: kein deutscher Text' (-not $l.Count) ($l -join ' | ')
      Save-Shot 'sprache-en-quellen'
      $SrcRows.Keys | Where-Object { $_ -notin 'mine', 'own' } | Select-Object -First 1 | ForEach-Object { $script:AskId = $_; Update-SourceRow $_ }; $true }
    { $win.UpdateLayout(); $l = Left; Check 'Rueckfrage beim Entfernen: kein deutscher Text' (-not $l.Count) ($l -join ' | ')
      Click $ui.BtnManageClose; Click $ui.BtnAdd; $ui.SrcUrl.Text = 'https://github.com/JanDeDobbeleer/oh-my-posh'; Click $ui.BtnFind; $true }
    { if (-not $ui.BtnFind.IsEnabled) { return $false }; $win.UpdateLayout()
      $Log.Add("       $($ui.SrcInfo.Text)")
      $l = Left; Check 'Themes hinzufuegen: kein deutscher Text' (-not $l.Count) ($l -join ' | ')
      Click $ui.BtnCancel; $true }
    { Check 'Quellenname Diskussionen' ((Get-SourceTitle ([pscustomobject]@{ Id = 'x'; Title = 'Diskussionen (oh-my-posh)' })) -eq 'Discussions (oh-my-posh)')
      $ui.LangDe.IsChecked = $true; $true }
    { $win.UpdateLayout(); $t = @(Get-Texts $ui.Root)
      $diff = @(Compare-Object $deutsch $t | Where-Object InputObject -notmatch 'Theme|^\d+$' | ForEach-Object InputObject)
      Check 'Zurueck auf Deutsch' ($t -contains 'Anwenden' -and $t -contains 'Alle Themes' -and -not ($t -contains 'Apply')) ($diff -join ' | ')
      $ui.LangEn.IsChecked = $true; $true }
  ) }
$script:shotTimer = [Windows.Threading.DispatcherTimer]::new(); $shotTimer.Interval = '0:0:0.4'
$shotTimer.Add_Tick({
    try { if ($script:Step -lt $steps.Count -and (& $steps[$script:Step] | Select-Object -Last 1)) { $script:Step++ } }
    catch { $Log.Add("FEHLER Schritt $($script:Step): $_ $($_.ScriptStackTrace)"); $script:Step = 99 }
    if ($script:Step -ge $steps.Count) { $shotTimer.Stop(); [IO.File]::WriteAllLines([IO.Path]::Combine($Shot, "log$env:POSHNEXT_LAUF.txt"), $Log); $win.Close() }
  })
$shotTimer.Start()
