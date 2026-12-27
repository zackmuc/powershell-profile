# Wird von Test-Thema.ps1 ueber ThemeManager.ps1 -ShotScript geladen.
$script:Log = [Collections.Generic.List[string]]::new()
function script:Check([string]$n, [bool]$ok, $info = '') { $Log.Add($(if ($ok) { 'OK     ' } else { 'FEHLER ' }) + $n + $(if ("$info") { "  [$info]" })) }
function script:Click($b) { $b.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent)) }
function script:Rows { @($ui.FoundList.ItemsSource) }
function script:Names-Unique { $g = @($Themes.Values | ForEach-Object Name | Group-Object | Where-Object Count -gt 1); , $g }
function script:Save-Shot([string]$Name) {
  $win.UpdateLayout()
  $b = [Windows.Media.Imaging.RenderTargetBitmap]::new([int]$ui.Root.ActualWidth, [int]$ui.Root.ActualHeight, 96, 96, 'Pbgra32'); $b.Render($ui.Root)
  $e = [Windows.Media.Imaging.JpegBitmapEncoder]::new(); $e.QualityLevel = 80; $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($b))
  $f = [IO.File]::Create([IO.Path]::Combine($Shot, "$Name.jpg")); $e.Save($f); $f.Dispose()
}
$script:idle = { $script:Rendering -eq 0 -and -not $script:Rest.Count -and -not @($jobs).Count }
$script:url = 'https://github.com/topics/oh-my-posh-theme'
$script:search = { Click $ui.BtnAdd; $ui.SrcUrl.Text = $url; $ui.FoundList.ItemsSource = $null; Click $ui.BtnFind }
$script:Step = 0
$script:steps = @(
  { if (-not (& $idle)) { return $false }
    Check 'Vorhandene Sammlung: jeder Name nur einmal' (-not (Names-Unique).Count) (@($Themes.Values | ForEach-Object Name | Where-Object { $_ -match '\(' }) -join ', ')
    $script:clock = [Diagnostics.Stopwatch]::StartNew(); & $search; $true }
  { if (-not $ui.BtnFind.IsEnabled) { return $false }
    $r = Rows; $Log.Add("       Suche $([int]$clock.Elapsed.TotalSeconds) s. $($ui.SrcInfo.Text)")
    Check 'Themen-Seite liefert viele Themes' ($r.Count -gt 200 -and $script:Found.Kind -eq 'Themenseite') "$($r.Count)"
    Check 'Nichts ist vorausgewaehlt' (-not @($r | Where-Object Use).Count)
    Check 'Neue Eintraege nennen den Autor' (($r | Where-Object { -not $_.Known } | Select-Object -First 1).Note -ne '')
    # Ein Theme unter anderer Adresse in die Sammlung legen: die Suche muss den gleichen Inhalt erkennen
    $script:twin = $r | Where-Object { -not $_.Known -and $_.Theme.Name -match '^[\w-]+$' } | Select-Object -First 1
    $c = New-ThemeItem 'zwilling' 'https://example.invalid/zwilling.omp.json' 'test'
    $ext = if ($twin.Theme.Url -match $ThemePattern) { $Matches[1] }
    [IO.File]::WriteAllText("$ThemeDir\$($c.Id).omp.$ext", (Get-ThemeText $twin.Theme.Url))
    [void](Add-Theme $c 'mine' $false)
    # Zwei Themes mit gleichem Namen aus verschiedenen Projekten
    $script:pair = @($r | Where-Object { -not $_.Known -and $_.Theme.Id -ne $twin.Theme.Id } | Group-Object { $_.Theme.Name } | Where-Object Count -gt 1 | Select-Object -First 1).Group | Select-Object -First 2
    & $search; $true }
  { if (-not $ui.BtnFind.IsEnabled) { return $false }
    $r = Rows
    $t = $r | Where-Object { $_.Theme.Id -eq $twin.Theme.Id }
    Check 'Gleicher Inhalt wird erkannt und nicht angehakt' ($t.Note -eq 'gleich wie »zwilling«' -and -not $t.Use) "$($t.Name): $($t.Note)"
    foreach ($x in $r) { if ($x.Theme.Id -in $pair.Theme.Id) { $x.Use = $true } }
    $script:before = $Themes.Count
    $ui.FoundList.ScrollIntoView($ui.FoundList.Items[0]); Save-Shot 'thema-liste'
    Click $ui.BtnImport; $true }
  { if (-not (& $idle)) { return $false }
    $n = @($pair | ForEach-Object { $Themes[$_.Theme.Id].Name })
    Check 'Nur die angehakten wurden uebernommen' ($Themes.Count -eq $before + 2) "$($Themes.Count - $before)"
    Check 'Gleicher Name: der zweite bekommt den Autor dazu' ($n.Count -eq 2 -and $n[0] -ne $n[1] -and "$n" -match '\(') ($n -join ' / ')
    Check 'Meldung nennt das' ($ui.ToastText.Text -match 'in Klammern') $ui.ToastText.Text
    $src = $Sources.Values | Where-Object Kind -eq 'Themenseite'
    Check 'Quelle ist gespeichert' ($src -and $src.Url -eq $url -and @(([IO.File]::ReadAllText($LibFile) | ConvertFrom-Json).Sources | Where-Object Kind -eq 'Themenseite').Count -eq 1) "$($src.Title)"
    $script:sid = $src.Id
    Click $ui.BtnScan; $true }
  { if (-not $ui.BtnScan.IsEnabled -or -not (& $idle)) { return $false }
    Check '»Nach neuen Themes suchen« holt von der Themen-Seite nichts dazu' (@($Themes.Values | Where-Object { $sid -in $_.Src }).Count -eq 2) "$(@($Themes.Values | Where-Object { $sid -in $_.Src }).Count)"
    Check 'Danach immer noch jeder Name nur einmal' (-not (Names-Unique).Count)
    $true }
)
$script:shotTimer = [Windows.Threading.DispatcherTimer]::new(); $shotTimer.Interval = '0:0:0.5'
$shotTimer.Add_Tick({
    try { if ($script:Step -lt $steps.Count -and (& $steps[$script:Step] | Select-Object -Last 1)) { $script:Step++ } }
    catch { $Log.Add("FEHLER Schritt $($script:Step): $_ $($_.ScriptStackTrace)"); $script:Step = 99 }
    if ($script:Step -ge $steps.Count) { $shotTimer.Stop(); [IO.File]::WriteAllLines([IO.Path]::Combine($Shot, 'log.txt'), $Log); $win.Close() }
  })
$shotTimer.Start()
