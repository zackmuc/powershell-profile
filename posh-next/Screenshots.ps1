# Wird von ThemeManager.ps1 -Shot <Ordner> geladen: bedient die Oberflaeche und speichert Bilder.
[void][IO.Directory]::CreateDirectory($Shot)
function script:Save-Shot([string]$Name) {
  $win.UpdateLayout(); $s = 1.5
  $b = [Windows.Media.Imaging.RenderTargetBitmap]::new([int]($ui.Root.ActualWidth * $s), [int]($ui.Root.ActualHeight * $s), 96 * $s, 96 * $s, 'Pbgra32')
  $b.Render($ui.Root)
  $e = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($b))
  $f = [IO.File]::Create([IO.Path]::Combine($Shot, "$Name.png")); $e.Save($f); $f.Dispose()
}
function script:Select-ByName([string]$n) { $t = $Themes.Values | Where-Object Name -eq $n | Select-Object -First 1; if ($t) { $script:Selected = $t; $ui.Cards.SelectedItem = $t.PSObject.BaseObject; Show-Hero; $ui.Cards.ScrollIntoView($t) } }
$script:ShotLog = [Collections.Generic.List[string]]::new()
$script:Step = 0; $script:Clock = [Diagnostics.Stopwatch]::StartNew()
$script:steps = @(
  { if ($script:Rendering -gt 0 -or $script:ScanLeft -gt 0) { return $false }; $ShotLog.Add("Alles geladen nach $($Clock.ElapsedMilliseconds) ms, $($Themes.Count) Themes, ohne Vorschau: $((@($Themes.Values | Where-Object { -not $_.Image }) | ForEach-Object { "$($_.Name) [$($_.Status)]" }) -join '; ')")
    $ui.Toast.Visibility = 'Collapsed'; foreach ($n in 'atomic', 'fcb', 'night-owl') { $t = $Themes.Values | Where-Object Name -eq $n | Select-Object -First 1; if ($t) { Set-Fav $t $true } }; Update-Nav; Select-ByName 'atomic'; $true }
  { Save-Shot '1-uebersicht'; $ui.Search.Text = 'python'; $true }
  { Select-ByName 'night-owl'; $true }
  { Save-Shot '2-suche'; $ui.Search.Text = ''; $script:NavId = 'fav'; Update-Nav; Update-Cards; Select-ByName 'fcb'; $true }
  { Save-Shot '3-favoriten'; $script:NavId = 'all'; Update-Nav; Update-Cards; $ui.BtnAdd.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent)); $ui.SrcUrl.Text = 'https://github.com/zackmuc'; Find-Source; $true }
  { if (-not $ui.BtnFind.IsEnabled) { return $false }; $ShotLog.Add($ui.SrcInfo.Text + " / $($script:LastError)"); $ui.SrcUrl.Text = 'https://github.com/JanDeDobbeleer/oh-my-posh/discussions/categories/themes'; Find-Source; $true }
  { if (-not $ui.BtnFind.IsEnabled) { return $false }; $ShotLog.Add($ui.SrcInfo.Text); Save-Shot '4-quelle-hinzufuegen'
    $click = [Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent)
    $cnt = { @($ui.FoundList.ItemsSource | ForEach-Object { $_.Use } | Where-Object { $_ }).Count }
    $ui.BtnNone.RaiseEvent($click); $n0 = & $cnt; $ui.BtnAll.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent)); $n1 = & $cnt; $ShotLog.Add("Keine -> $n0 gewaehlt, Alle -> $n1 gewaehlt"); Import-Found; $true }
  { if ($script:Rendering -gt 0) { return $false }; $ShotLog.Add($ui.ToastText.Text); $ui.Toast.Visibility = 'Collapsed'; $script:NavId = 'all'; Update-Nav; Update-Cards; Show-Manage; foreach ($id in @($Sources.Keys)) { Start-SourceCheck $id }; $true }
  { if (@($Checks.Values | Where-Object { $_.State -eq 'laeuft' }).Count) { return $false }; foreach ($c in $Checks.Values) { $ShotLog.Add("$($Sources[$c.Id].Title): $($c.State) - $($c.Text)") }
    Save-Shot '9-quellen'; $script:AskId = @($Sources.Keys)[-1]; Update-SourceRow $script:AskId; $true }
  { Save-Shot '9-quellen-entfernen'; $ui.Manage.Visibility = 'Collapsed'; Set-Mode 'Light'; Select-ByName 'M365Princess'; $true }
  { Save-Shot '5-hell'
    $had = [IO.File]::Exists($ActiveFile); if (-not $had) { $ui.BtnApply.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent)); $ShotLog.Add('Anwenden -> ' + ([IO.File]::ReadAllText($ActiveFile) | ConvertFrom-Json).Name + ' / Anzeige: ' + $ui.ActiveName.Text); [IO.File]::Delete($ActiveFile) } [IO.File]::WriteAllLines([IO.Path]::Combine($Shot, 'log.txt'), $ShotLog); $win.Close(); $true }
)
$script:shotTimer = [Windows.Threading.DispatcherTimer]::new(); $shotTimer.Interval = '0:0:0.4'
$shotTimer.Add_Tick({
    try { if ($script:Step -lt $steps.Count -and (& $steps[$script:Step] | Select-Object -Last 1)) { $script:Step++ } }
    catch { [IO.File]::WriteAllText([IO.Path]::Combine($Shot, 'fehler.txt'), "Schritt $($script:Step): $_ `n$($_.ScriptStackTrace)"); $shotTimer.Stop(); $win.Close() }
    if ($script:Step -ge $steps.Count) { $shotTimer.Stop() }
  })
$shotTimer.Start()
