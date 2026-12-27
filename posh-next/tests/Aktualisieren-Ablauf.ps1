# Wird von Test-Aktualisieren.ps1 ueber ThemeManager.ps1 -ShotScript geladen: drueckt "Themes aktualisieren".
$script:Log = [Collections.Generic.List[string]]::new()
function script:Check([string]$n, [bool]$ok, $info = '') { $Log.Add($(if ($ok) { 'OK     ' } else { 'FEHLER ' }) + $n + $(if ("$info") { "  [$info]" })) }
$script:idle = { $script:Rendering -eq 0 -and -not $script:Rest.Count -and -not @($jobs).Count }
$script:Step = 0
$script:steps = @(
  { if (-not (& $idle)) { return $false }
    $script:ziel = [IO.File]::ReadAllText("$Shot\ziel.txt"); $script:kept = @($Themes.Values | Where-Object { -not $_.Removed })
    $script:withPic = @($kept | Where-Object Image).Count; $script:out = @($Themes.Values | Where-Object Removed).Count
    $script:before = @{}; foreach ($x in $kept) { $before[$x.Id] = $x.Image }
    $script:errors = $global:Error.Count
    $script:clock = [Diagnostics.Stopwatch]::StartNew()
    $ui.BtnUpdate.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
    Check 'Waehrend des Laufs gesperrt, mit Fortschritt' (-not $ui.BtnUpdate.IsEnabled -and -not $ui.BtnScan.IsEnabled -and $ui.UpdateText.Text -match ' von ') $ui.UpdateText.Text
    Check 'Alte Bilder bleiben solange stehen' (@($kept | Where-Object Image).Count -eq $withPic) "$withPic"
    $true }
  { if (-not $ui.BtnUpdate.IsEnabled) { return $false }; $script:msg = $ui.ToastText.Text; $true }
  { if (-not (& $idle)) { return $false }
    $Log.Add("       $($kept.Count) Themes in $([int]$clock.Elapsed.TotalSeconds) s. Meldung: $msg")
    Check 'Knopf wieder frei und beschriftet' ($ui.BtnScan.IsEnabled -and $ui.UpdateText.Text -eq 'Themes aktualisieren') $ui.UpdateText.Text
    $t = $Themes[$ziel]; $txt = [IO.File]::ReadAllText($t.File)
    Check 'Veraltetes Theme ist wieder wie im Netz' ($txt -notmatch 'veraltet' -and $t.Image -and $u.Changed -ne 0) $t.Name
    Check 'Meldung nennt Aenderung und Fehlende' ($msg -match 'ge(ä)ndert' -and $msg -match 'nicht erreichbar') $msg
    $g = $Themes['feedfacefeedface']
    Check 'Nicht erreichbares behaelt Datei und Bild' ([IO.File]::ReadAllText($g.File) -match 'alt ' -and $g.Image)
    Check 'Keine Vorschau ging verloren' (@($kept | Where-Object Image).Count -ge $withPic) "$(@($kept | Where-Object Image).Count) / $withPic"
    $new = @($kept | Where-Object { $_.Image -and -not [object]::ReferenceEquals($_.Image, $before[$_.Id]) }).Count
    Check 'Jede Vorschau wurde neu gezeichnet' ($new -ge $withPic - 3) "$new / $withPic"
    Check 'Kartenbilder neu gespeichert' ([IO.Directory]::GetFiles($PreviewDir, '*.card.png').Count -ge $withPic - 3) "$([IO.Directory]::GetFiles($PreviewDir, '*.card.png').Count)"
    Check 'Keine Fehler im Hintergrund' ($global:Error.Count -eq $errors) "$(if ($global:Error.Count -ne $errors) { $global:Error[0] })"
    Check 'Entfernte bleiben entfernt' (@($Themes.Values | Where-Object Removed).Count -eq $out) "$out"
    Set-Language 'en'; $win.UpdateLayout()
    Check 'Englisch: Beschriftung' ($ui.UpdateText.Text -eq 'Update themes') $ui.UpdateText.Text
    $true }
)
$script:shotTimer = [Windows.Threading.DispatcherTimer]::new(); $shotTimer.Interval = '0:0:0.4'
$shotTimer.Add_Tick({
    try { if ($script:Step -lt $steps.Count -and (& $steps[$script:Step] | Select-Object -Last 1)) { $script:Step++ } }
    catch { $Log.Add("FEHLER Schritt $($script:Step): $_ $($_.ScriptStackTrace)"); $script:Step = 99 }
    if ($script:Step -ge $steps.Count) { $shotTimer.Stop(); [IO.File]::WriteAllLines([IO.Path]::Combine($Shot, 'log.txt'), $Log); $win.Close() }
  })
$shotTimer.Start()
