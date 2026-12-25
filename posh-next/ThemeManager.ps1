# ThemeManager.ps1 - Prototyp der neuen Oberflaeche.   Start:  pwsh -File ThemeManager.ps1
# Aendert weder das echte Profil noch C:\_posh. Eigene Daten liegen in ~\.posh-next.
param([string]$Shot, [ValidateSet('', 'Dark', 'Light')][string]$Mode = '', [string]$ShotScript = 'Screenshots.ps1')

if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') { throw 'Bitte mit pwsh -STA starten.' }
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
$LibScript = [IO.Path]::Combine($PSScriptRoot, 'ThemeLib.ps1')
. $LibScript
if (-not [IO.Directory]::Exists("$DemoDir\.git")) { try { git init -q -b main $DemoDir 2>$null } catch {} }

# ---------------------------------------------------------------- Oberflaeche
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
  xmlns:shell="clr-namespace:System.Windows.Shell;assembly=PresentationFramework"
  Title="Posh Themes" Width="1440" Height="900" MinWidth="1020" MinHeight="640" WindowStartupLocation="CenterScreen"
  Background="{DynamicResource Bg}" Foreground="{DynamicResource Fg}" FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="14"
  UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
 <shell:WindowChrome.WindowChrome><shell:WindowChrome CaptionHeight="44" GlassFrameThickness="0,0,0,1" CornerRadius="0" ResizeBorderThickness="6" UseAeroCaptionButtons="False"/></shell:WindowChrome.WindowChrome>
 <Window.Resources>
  <SolidColorBrush x:Key="Bg" Color="#888888"/><SolidColorBrush x:Key="Side" Color="#888888"/><SolidColorBrush x:Key="Panel" Color="#888888"/><SolidColorBrush x:Key="Control" Color="#888888"/><SolidColorBrush x:Key="Control2" Color="#888888"/><SolidColorBrush x:Key="Fg" Color="#888888"/><SolidColorBrush x:Key="Dim" Color="#888888"/><SolidColorBrush x:Key="Accent" Color="#888888"/><SolidColorBrush x:Key="OnAccent" Color="#888888"/><SolidColorBrush x:Key="AccentText" Color="#888888"/>
  <Style x:Key="Icon" TargetType="TextBlock"><Setter Property="FontFamily" Value="Segoe Fluent Icons, Segoe MDL2 Assets"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="FontSize" Value="15"/></Style>
  <Style x:Key="DimText" TargetType="TextBlock"><Setter Property="Foreground" Value="{DynamicResource Dim}"/><Setter Property="VerticalAlignment" Value="Center"/></Style>
  <Style x:Key="Focus"><Setter Property="Control.Template"><Setter.Value><ControlTemplate><Rectangle RadiusX="8" RadiusY="8" Stroke="{DynamicResource Accent}" StrokeThickness="2" Margin="-2"/></ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="Button">
   <Setter Property="Foreground" Value="{DynamicResource Fg}"/><Setter Property="Background" Value="{DynamicResource Control}"/><Setter Property="Padding" Value="14,8"/>
   <Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="b" CornerRadius="8" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/></Border>
    <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.82"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.65"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}"><Setter Property="Background" Value="{DynamicResource Accent}"/><Setter Property="Foreground" Value="{DynamicResource OnAccent}"/><Setter Property="FontWeight" Value="SemiBold"/></Style>
  <Style x:Key="Ghost" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}"><Setter Property="Background" Value="Transparent"/><Setter Property="Padding" Value="8,6"/></Style>
  <Style x:Key="Caption" TargetType="Button"><Setter Property="Width" Value="46"/><Setter Property="Foreground" Value="{DynamicResource Fg}"/><Setter Property="shell:WindowChrome.IsHitTestVisibleInChrome" Value="True"/><Setter Property="Focusable" Value="False"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="b" Background="Transparent"><TextBlock Text="{TemplateBinding Content}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="10" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource Control}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Chip" TargetType="RadioButton"><Setter Property="Foreground" Value="{DynamicResource Dim}"/><Setter Property="Margin" Value="0,0,6,0"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton"><Border x:Name="b" CornerRadius="8" Background="Transparent" Padding="12,6"><ContentPresenter/></Border>
    <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource Panel}"/></Trigger><Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource Control}"/><Setter Property="Foreground" Value="{DynamicResource Fg}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Field" TargetType="TextBox"><Setter Property="Foreground" Value="{DynamicResource Fg}"/><Setter Property="CaretBrush" Value="{DynamicResource Fg}"/><Setter Property="Background" Value="Transparent"/><Setter Property="BorderThickness" Value="0"/><Setter Property="VerticalContentAlignment" Value="Center"/></Style>
  <Style TargetType="ScrollBar"><Setter Property="Width" Value="10"/><Setter Property="MinWidth" Value="10"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar"><Track x:Name="PART_Track" IsDirectionReversed="True"><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border CornerRadius="3" Margin="2,0" Background="{DynamicResource Control2}"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb></Track></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="NavItem" TargetType="ListBoxItem"><Setter Property="Foreground" Value="{DynamicResource Fg}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="HorizontalContentAlignment" Value="Stretch"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Margin" Value="0,0,0,2"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><Border x:Name="b" CornerRadius="8" Padding="10,8" Background="Transparent"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource Panel}"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource Control}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="CardItem" TargetType="ListBoxItem"><Setter Property="Foreground" Value="{DynamicResource Fg}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="HorizontalContentAlignment" Value="Stretch"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/><Setter Property="Margin" Value="0,0,14,14"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><Border x:Name="b" CornerRadius="12" BorderThickness="2" BorderBrush="Transparent" Background="{DynamicResource Panel}"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource Control}"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <DataTemplate x:Key="Swatch"><Ellipse Width="11" Height="11" Margin="0,0,4,0" Fill="{Binding}" Stroke="{DynamicResource Control2}" StrokeThickness="1"/></DataTemplate>
  <DataTemplate x:Key="Card"><StackPanel Margin="8,8,8,10">
    <Border Height="92" CornerRadius="7" Background="{Binding TermBg}" Padding="14,0,0,0" ClipToBounds="True"><Grid>
      <Image Source="{Binding Image}" Width="{Binding CardW}" Height="{Binding CardH}" HorizontalAlignment="Left" VerticalAlignment="Center"/>
      <TextBlock Text="{Binding Status}" Foreground="#9AA0AA" FontSize="12" VerticalAlignment="Center" HorizontalAlignment="Center" Margin="0,0,14,0" TextWrapping="Wrap" TextAlignment="Center"/></Grid></Border>
    <Grid Margin="6,10,0,0"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <StackPanel><StackPanel Orientation="Horizontal"><TextBlock Text="{Binding Name}" FontWeight="SemiBold" TextTrimming="CharacterEllipsis" MaxWidth="210"/><TextBlock Text="{Binding Badge}" Foreground="{DynamicResource AccentText}" FontSize="12" FontWeight="SemiBold" Margin="8,0,0,0" VerticalAlignment="Center"/></StackPanel>
        <TextBlock Text="{Binding Author}" FontSize="12" Foreground="{DynamicResource Dim}" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/></StackPanel>
      <Button Grid.Column="1" Style="{StaticResource Ghost}" Tag="fav" ToolTip="Favorit" VerticalAlignment="Center"><TextBlock Style="{StaticResource Icon}" Text="{Binding Heart}" Foreground="{Binding HeartBrush}"/></Button></Grid></StackPanel></DataTemplate>
  <DataTemplate x:Key="Nav"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="28"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Icon}" Text="{Binding Icon}" Foreground="{DynamicResource Dim}"/><TextBlock Grid.Column="1" Text="{Binding Title}" TextTrimming="CharacterEllipsis" ToolTip="{Binding Url}"/><TextBlock Grid.Column="2" Text="{Binding Count}" Style="{StaticResource DimText}" FontSize="12" Margin="8,0,0,0"/></Grid></DataTemplate>
  <DataTemplate x:Key="Found"><CheckBox IsChecked="{Binding Use, Mode=TwoWay}" Foreground="{DynamicResource Fg}" Margin="4,5" VerticalContentAlignment="Center"><StackPanel Orientation="Horizontal" Margin="4,0,0,0"><TextBlock Text="{Binding Name}"/><TextBlock Text="{Binding Note}" Foreground="{DynamicResource Dim}" FontSize="12" Margin="8,0,0,0" VerticalAlignment="Center"/></StackPanel></CheckBox></DataTemplate>
  <DataTemplate x:Key="SourceRow"><Border CornerRadius="10" Background="{DynamicResource Bg}" Padding="14,12" Margin="0,0,8,8"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="34"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <TextBlock Style="{StaticResource Icon}" Text="{Binding Icon}" Foreground="{DynamicResource Dim}" VerticalAlignment="Top" Margin="0,3,0,0"/>
    <StackPanel Grid.Column="1" Margin="0,0,12,0">
      <StackPanel Orientation="Horizontal"><TextBlock Text="{Binding Title}" FontWeight="SemiBold" TextTrimming="CharacterEllipsis" MaxWidth="330"/><TextBlock Text="{Binding CountText}" Style="{StaticResource DimText}" FontSize="12" Margin="10,1,0,0"/></StackPanel>
      <TextBlock Text="{Binding Url}" ToolTip="{Binding Url}" FontSize="12" Foreground="{DynamicResource Dim}" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
      <StackPanel Visibility="{Binding StatusVis}" Margin="0,8,0,0"><DockPanel><TextBlock Style="{StaticResource Icon}" FontSize="13" Text="{Binding StatusIcon}" Foreground="{Binding StatusBrush}" VerticalAlignment="Top" Margin="0,3,8,0"/><TextBlock Text="{Binding Status}" ToolTip="{Binding Tip}" FontSize="13" TextWrapping="Wrap"/></DockPanel></StackPanel>
      <TextBlock Text="{Binding AskText}" Visibility="{Binding AskVis}" FontSize="13" TextWrapping="Wrap" Margin="0,8,0,0"/></StackPanel>
    <StackPanel Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center" Visibility="{Binding BtnVis}"><Button Tag="check" Content="Prüfen" Padding="12,6" IsEnabled="{Binding Idle}"/><Button Tag="rm" Style="{StaticResource Ghost}" ToolTip="Quelle entfernen" AutomationProperties.Name="Quelle entfernen" Margin="4,0,0,0" Visibility="{Binding RmVis}"><TextBlock Style="{StaticResource Icon}" Text="&#xE74D;"/></Button></StackPanel>
    <StackPanel Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center" Visibility="{Binding AskVis}"><Button Tag="no" Content="Behalten" Padding="12,6" Margin="0,0,6,0"/><Button Tag="yes" Style="{StaticResource Primary}" Content="Entfernen" Padding="12,6"/></StackPanel></Grid></Border></DataTemplate>
 </Window.Resources>
 <Grid x:Name="Root" Background="{DynamicResource Bg}">
  <Grid.ColumnDefinitions><ColumnDefinition Width="256"/><ColumnDefinition/></Grid.ColumnDefinitions>
  <Border Background="{DynamicResource Side}"><DockPanel Margin="14,12,14,14" LastChildFill="True">
    <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="8,2,0,20"><Border Width="28" Height="28" CornerRadius="8" Background="{DynamicResource Accent}"><TextBlock Text="❯" Foreground="{DynamicResource OnAccent}" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><TextBlock Text="Posh Themes" FontSize="16" FontWeight="SemiBold" VerticalAlignment="Center" Margin="10,0,0,0"/></StackPanel>
    <StackPanel DockPanel.Dock="Bottom"><Button x:Name="BtnAdd" HorizontalContentAlignment="Left" Margin="0,0,0,8"><StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE710;" Margin="0,0,10,0"/><TextBlock Text="Quelle hinzufügen"/></StackPanel></Button>
      <Button x:Name="BtnManage" Style="{StaticResource Ghost}" Padding="14,8" HorizontalContentAlignment="Left"><StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE713;" Margin="0,0,10,0"/><TextBlock Text="Quellen verwalten"/></StackPanel></Button>
      <Button x:Name="BtnScan" Style="{StaticResource Ghost}" Padding="14,8" HorizontalContentAlignment="Left"><StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE72C;" Margin="0,0,10,0"/><TextBlock Text="Nach neuen Themes suchen"/></StackPanel></Button>
      <Border Height="1" Background="{DynamicResource Control}" Margin="0,12"/><TextBlock Text="Aktives Theme" FontSize="12" Style="{StaticResource DimText}" Margin="8,0"/><TextBlock x:Name="ActiveName" FontWeight="SemiBold" Margin="8,2,8,0" TextTrimming="CharacterEllipsis"/></StackPanel>
    <ListBox x:Name="Nav" Background="Transparent" BorderThickness="0" ItemTemplate="{StaticResource Nav}" ItemContainerStyle="{StaticResource NavItem}" ScrollViewer.HorizontalScrollBarVisibility="Disabled"/>
  </DockPanel></Border>
  <Grid Grid.Column="1" Margin="28,8,14,0"><Grid.RowDefinitions><RowDefinition Height="44"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition/></Grid.RowDefinitions>
    <Border Background="{DynamicResource Panel}" CornerRadius="8" Width="400" Height="36" HorizontalAlignment="Left" shell:WindowChrome.IsHitTestVisibleInChrome="True"><Grid><TextBlock Style="{StaticResource Icon}" Text="&#xE721;" Foreground="{DynamicResource Dim}" Margin="12,0,0,0" HorizontalAlignment="Left"/><TextBlock x:Name="SearchHint" Text="Name, Autor oder Segment suchen, z. B. git" Style="{StaticResource DimText}" Margin="40,0,0,0" IsHitTestVisible="False"/><TextBox x:Name="Search" Style="{StaticResource Field}" Margin="37,0,10,0"/></Grid></Border>
    <Grid Grid.Row="1" Margin="0,14,14,0" x:Name="Hero"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <Border x:Name="Stage" CornerRadius="12" Background="#151515" Padding="26,0" Height="150"><Grid>
        <Viewbox x:Name="HeroBox" Stretch="Uniform" StretchDirection="Both" HorizontalAlignment="Left" MaxHeight="112"><Image x:Name="HeroImg" Stretch="None"/></Viewbox>
        <StackPanel x:Name="HeroNote" VerticalAlignment="Center" HorizontalAlignment="Center"><TextBlock x:Name="HeroText" Foreground="#B9BEC8" HorizontalAlignment="Center" TextWrapping="Wrap"/><Button x:Name="BtnAllow" Content="Trotzdem Vorschau erzeugen" Margin="0,12,0,0" HorizontalAlignment="Center"/></StackPanel></Grid></Border>
      <Grid Grid.Row="1" Margin="0,16,0,0"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <StackPanel><StackPanel Orientation="Horizontal"><TextBlock x:Name="HeroName" FontSize="26" FontWeight="SemiBold" FontFamily="Segoe UI Variable Display, Segoe UI"/><TextBlock x:Name="HeroAuthor" Style="{StaticResource DimText}" Margin="12,8,0,0"/><ItemsControl x:Name="HeroColors" ItemTemplate="{StaticResource Swatch}" Margin="16,9,0,0" VerticalAlignment="Center"><ItemsControl.ItemsPanel><ItemsPanelTemplate><StackPanel Orientation="Horizontal"/></ItemsPanelTemplate></ItemsControl.ItemsPanel></ItemsControl></StackPanel>
          <TextBlock x:Name="HeroSegs" Style="{StaticResource DimText}" Margin="0,4,20,0" TextTrimming="CharacterEllipsis" HorizontalAlignment="Left"/></StackPanel>
        <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center"><Button x:Name="BtnFav" Style="{StaticResource Ghost}" ToolTip="Favorit" Padding="10,8" Margin="0,0,4,0"><TextBlock x:Name="FavIcon" Style="{StaticResource Icon}" FontSize="18"/></Button><Button x:Name="BtnTry" Margin="0,0,8,0" ToolTip="Öffnet ein neues Fenster mit diesem Theme"><TextBlock Text="Im Terminal testen"/></Button><Button x:Name="BtnApply" Style="{StaticResource Primary}" Padding="22,8"><TextBlock Text="Anwenden"/></Button></StackPanel></Grid></Grid>
    <Grid Grid.Row="2" Margin="0,22,14,12"><StackPanel x:Name="Chips" Orientation="Horizontal" Margin="-12,0,0,0">
        <RadioButton Style="{StaticResource Chip}" GroupName="f" Content="Alle" Tag="" IsChecked="True" Margin="12,0,6,0"/><RadioButton Style="{StaticResource Chip}" GroupName="f" Content="Powerline" Tag="Powerline"/><RadioButton Style="{StaticResource Chip}" GroupName="f" Content="Minimal" Tag="Minimal"/><RadioButton Style="{StaticResource Chip}" GroupName="f" Content="Einzeilig" Tag="1"/><RadioButton Style="{StaticResource Chip}" GroupName="f" Content="Mehrzeilig" Tag="2"/></StackPanel>
      <TextBlock x:Name="Info" Style="{StaticResource DimText}" HorizontalAlignment="Right"/></Grid>
    <ListBox x:Name="Cards" Grid.Row="3" Background="Transparent" BorderThickness="0" ItemTemplate="{StaticResource Card}" ItemContainerStyle="{StaticResource CardItem}" ScrollViewer.HorizontalScrollBarVisibility="Disabled" ScrollViewer.CanContentScroll="False"><ListBox.ItemsPanel><ItemsPanelTemplate><UniformGrid Columns="3" VerticalAlignment="Top"/></ItemsPanelTemplate></ListBox.ItemsPanel></ListBox>
    <StackPanel x:Name="Empty" Grid.Row="3" VerticalAlignment="Center" HorizontalAlignment="Center" Visibility="Collapsed"><TextBlock x:Name="EmptyText" Style="{StaticResource DimText}" HorizontalAlignment="Center"/></StackPanel>
  </Grid>
  <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Height="34"><Button x:Name="BtnMode" Style="{StaticResource Caption}" Content="&#xE706;" ToolTip="Hell/Dunkel"/><Button x:Name="CapMin" Style="{StaticResource Caption}" Content="&#xE921;"/><Button x:Name="CapMax" Style="{StaticResource Caption}" Content="&#xE922;"/><Button x:Name="CapClose" Style="{StaticResource Caption}" Content="&#xE8BB;"/></StackPanel>
  <Grid x:Name="Manage" Grid.ColumnSpan="2" Visibility="Collapsed"><Rectangle Fill="#000000" Opacity="0.6"/>
   <Border Background="{DynamicResource Side}" CornerRadius="16" Width="760" VerticalAlignment="Center" HorizontalAlignment="Center" Padding="28,24"><StackPanel>
     <TextBlock Text="Quellen verwalten" FontSize="22" FontWeight="SemiBold" FontFamily="Segoe UI Variable Display, Segoe UI"/>
     <TextBlock Style="{StaticResource DimText}" TextWrapping="Wrap" Margin="0,6,0,16" Text="»Prüfen« schaut nach, ob es die Quelle und ihre Themes noch gibt, und ändert nichts. Beim Entfernen bleiben Favoriten und das aktive Theme erhalten."/>
     <ItemsControl x:Name="SrcList" ItemTemplate="{StaticResource SourceRow}" Focusable="False"><ItemsControl.Template><ControlTemplate TargetType="ItemsControl"><ScrollViewer VerticalScrollBarVisibility="Auto" MaxHeight="430" Focusable="False"><ItemsPresenter/></ScrollViewer></ControlTemplate></ItemsControl.Template></ItemsControl>
     <Grid Margin="0,12,0,0"><Button x:Name="BtnCheckAll" Content="Alle prüfen" HorizontalAlignment="Left"/><Button x:Name="BtnManageClose" Style="{StaticResource Primary}" Content="Fertig" HorizontalAlignment="Right"/></Grid>
   </StackPanel></Border></Grid>
  <Border x:Name="Toast" Grid.Column="1" VerticalAlignment="Bottom" HorizontalAlignment="Center" Margin="0,0,0,24" CornerRadius="10" Padding="18,11" Background="{DynamicResource Fg}" Visibility="Collapsed"><TextBlock x:Name="ToastText" Foreground="{DynamicResource Bg}"/></Border>
  <Grid x:Name="Overlay" Grid.ColumnSpan="2" Visibility="Collapsed"><Rectangle Fill="#000000" Opacity="0.6"/>
   <Border Background="{DynamicResource Side}" CornerRadius="16" Width="660" VerticalAlignment="Center" HorizontalAlignment="Center" Padding="28,24"><StackPanel>
     <TextBlock Text="Themes hinzufügen" FontSize="22" FontWeight="SemiBold" FontFamily="Segoe UI Variable Display, Segoe UI"/>
     <TextBlock Style="{StaticResource DimText}" TextWrapping="Wrap" Margin="0,6,0,16" Text="Gib eine Haupt-URL an, dann werden alle Themes dort gefunden: GitHub-Repo, Ordner, Profil oder Diskussionen, Gist-Sammlung oder Webseite. Ein Link auf ein einzelnes Theme geht auch."/>
     <Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><Border Background="{DynamicResource Control}" CornerRadius="8" Height="40"><TextBox x:Name="SrcUrl" Style="{StaticResource Field}" Margin="10,0"/></Border><Button x:Name="BtnFind" Grid.Column="1" Style="{StaticResource Primary}" Margin="8,0,0,0" Content="Suchen"/></Grid>
     <TextBlock x:Name="SrcInfo" TextWrapping="Wrap" Margin="0,16,0,8"/>
     <ListBox x:Name="FoundList" Height="290" Background="{DynamicResource Panel}" BorderThickness="0" Padding="8" ItemTemplate="{StaticResource Found}" ScrollViewer.HorizontalScrollBarVisibility="Disabled" ScrollViewer.CanContentScroll="False"><ListBox.ItemContainerStyle><Style TargetType="ListBoxItem"><Setter Property="Focusable" Value="False"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><ContentPresenter/></ControlTemplate></Setter.Value></Setter></Style></ListBox.ItemContainerStyle><ListBox.ItemsPanel><ItemsPanelTemplate><UniformGrid Columns="2" VerticalAlignment="Top"/></ItemsPanelTemplate></ListBox.ItemsPanel></ListBox>
     <Grid Margin="0,18,0,0"><StackPanel Orientation="Horizontal"><Button x:Name="BtnAll" Style="{StaticResource Ghost}" Content="Alle"/><Button x:Name="BtnNone" Style="{StaticResource Ghost}" Content="Keine"/></StackPanel><StackPanel Orientation="Horizontal" HorizontalAlignment="Right"><Button x:Name="BtnCancel" Content="Abbrechen" Margin="0,0,8,0"/><Button x:Name="BtnImport" Style="{StaticResource Primary}" Content="Übernehmen"/></StackPanel></Grid>
   </StackPanel></Border></Grid>
 </Grid>
</Window>
'@
$win = [Windows.Markup.XamlReader]::Load([Xml.XmlNodeReader]::new($xaml))
$ui = @{}
foreach ($n in $xaml.SelectNodes("//*[@*[local-name()='Name' and namespace-uri()='http://schemas.microsoft.com/winfx/2006/xaml']]")) {
  $name = $n.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml'); $el = $win.FindName($name); if ($el) { $ui[$name] = $el }
}

# ---------------------------------------------------------------- Farben
function New-Brush([string]$c) { $b = [Windows.Media.SolidColorBrush]::new([Windows.Media.ColorConverter]::ConvertFromString($c)); $b.Freeze(); $b }
$HeartOn = New-Brush '#E5484D'
function Set-Mode([string]$m) {
  $script:Mode = $m
  $p = if ($m -eq 'Light') { @{ Bg = '#FBFBFC'; Side = '#F1F2F4'; Panel = '#F0F1F3'; Control = '#E2E4E8'; Control2 = '#B9BDC6'; Fg = '#17181B'; Dim = '#5A5F69'; Accent = '#C8102E'; OnAccent = '#FFFFFF'; AccentText = '#B00D27' } }
  else { @{ Bg = '#17181B'; Side = '#1E1F23'; Panel = '#222429'; Control = '#30333A'; Control2 = '#4A4E58'; Fg = '#F1F2F4'; Dim = '#A2A7B1'; Accent = '#DC1F3C'; OnAccent = '#FFFFFF'; AccentText = '#FF7A8A' } }
  foreach ($k in $p.Keys) { $win.Resources[$k] = New-Brush $p[$k] }
  $script:HeartOff = New-Brush $p.Dim
  foreach ($t in $Themes.Values) { if (-not $t.Fav) { $t.HeartBrush = $HeartOff } }
  $ui.BtnMode.Content = if ($m -eq 'Light') { [string][char]0xE708 } else { [string][char]0xE706 }
  if ($script:Selected) { Show-Hero }
}

# ---------------------------------------------------------------- Hintergrundarbeit
$pool = [runspacefactory]::CreateRunspacePool(1, 6); $pool.ApartmentState = 'STA'; $pool.ThreadOptions = 'ReuseThread'; $pool.Open()
$jobs = [Collections.Generic.List[object]]::new()
function Start-Job2([string]$Code, [object[]]$Arg, [scriptblock]$Done) {
  $ps = [powershell]::Create(); $ps.RunspacePool = $pool
  [void]$ps.AddScript("param(`$lib,`$a,`$b) if (-not `$global:libLoaded) { Add-Type -AssemblyName PresentationCore,PresentationFramework,WindowsBase; `$global:libLoaded = `$true }; . `$lib; $Code").AddArgument($LibScript)
  foreach ($a in $Arg) { [void]$ps.AddArgument($a) }
  $jobs.Add(@{ PS = $ps; Handle = $ps.BeginInvoke(); Done = $Done })
}
$LoadCode = '$r = Get-ThemeDetails $a -AllowCommands:$b; if ($r.Ok) { try { $r.Pic = ConvertFrom-PromptSvg $r.Svg } catch { $r.Ok = $false; $r.Error = $_.Exception.Message } }; $r'
$timer = [Windows.Threading.DispatcherTimer]::new(); $timer.Interval = [TimeSpan]::FromMilliseconds(40)
$timer.Add_Tick({
    $sw = [Diagnostics.Stopwatch]::StartNew()
    foreach ($j in @($jobs)) {
      if (-not $j.Handle.IsCompleted) { continue }
      [void]$jobs.Remove($j)
      $err = $null; $res = $null
      try { $res = $j.PS.EndInvoke($j.Handle) | Select-Object -Last 1 } catch { $err = $_.Exception.InnerException.Message ?? $_.Exception.Message }
      if (-not $res -and -not $err -and $j.PS.Streams.Error.Count) { $err = $j.PS.Streams.Error[0].Exception.Message }
      $j.PS.Dispose(); & $j.Done $res $err
      if ($sw.ElapsedMilliseconds -gt 25) { break }
    }
    Update-Info
  })

# ---------------------------------------------------------------- Bibliothek
$Themes = [Collections.Specialized.OrderedDictionary]::new(); $Sources = [ordered]@{}
$script:Selected = $null; $script:HeartOff = New-Brush '#A2A7B1'; $script:Rendering = 0; $script:NavId = 'all'
$TermDefault = New-Brush '#151515'

function Add-Theme($t, [string]$SourceId, [bool]$IsNew) {
  if ($Themes.Contains($t.Id)) { $x = $Themes[$t.Id]; if ($SourceId -notin $x.Src) { $x.Src = @($x.Src) + $SourceId }; return $false }
  $e = [Dynamic.ExpandoObject]::new()
  $vals = @{ Id = $t.Id; Name = $t.Name; Url = $t.Url; Author = $t.Author; Src = @($SourceId); Fav = $false; Heart = [string][char]0xEB51; HeartBrush = $HeartOff
    Image = $null; TermBg = $TermDefault; CardW = 0.0; CardH = 0.0; W = 0.0; H = 0.0; Status = 'Vorschau wird erzeugt …'; Badge = $(if ($IsNew) { 'Neu' } else { '' })
    Segments = @(); Style = ''; Lines = 0; File = ''; Colors = @(); HasCommand = $false; Loaded = $false }
  foreach ($k in $vals.Keys) { $e.$k = $vals[$k] }
  $Themes[$t.Id] = $e; return $true
}
function Request-Preview($t, [bool]$Allow = $false) {
  if ($t.Loaded -and -not $Allow) { return }
  $t.Loaded = $true; $script:Rendering++; if ('mine' -in $t.Src) { $Allow = $true }  # eigene Sammlung gilt als vertraut
  Start-Job2 $LoadCode @([pscustomobject]@{ Id = $t.Id; Url = $t.Url }, $Allow) {
    param($r, $err)
    $script:Rendering--
    if (-not $r) { return }
    $t = $Themes[$r.Id]; if (-not $t) { return }
    $t.Segments = $r.Segments; $t.Style = $r.Style; $t.Lines = $r.Lines; $t.File = $r.File; $t.HasCommand = $r.HasCommand
    if ($r.Ok) {
      $t.W = $r.Pic.Width; $t.H = $r.Pic.Height; $t.Colors = $r.Pic.Colors; $t.TermBg = New-Brush $r.Pic.Background
      $s = [Math]::Min(0.78, 84 / $t.H); $t.CardW = $t.W * $s; $t.CardH = $t.H * $s
      $t.Image = $r.Pic.Image; $t.Status = ''
    } else { $t.Status = if ($r.HasCommand) { $r.Error } elseif ($r.Error -match '404') { 'Quelle gibt es nicht mehr' } else { 'Keine Vorschau möglich' } }
    if ($script:Selected -and $script:Selected.Id -eq $t.Id) { Show-Hero }
  }
}
function Save-Library {
  if ($Shot -and -not $env:POSHNEXT_DATA) { return }  # Bilder und Tests veraendern die echte Sammlung nicht
  $o = @{ Sources = @($Sources.Values | Select-Object Id, Title, Kind, Url); Themes = @($Themes.Values | ForEach-Object { @{ Id = $_.Id; Name = $_.Name; Url = $_.Url; Author = $_.Author; Src = @($_.Src); Fav = $_.Fav } }) }
  [IO.File]::WriteAllText("$LibFile.tmp", ($o | ConvertTo-Json -Depth 5)); [IO.File]::Move("$LibFile.tmp", $LibFile, $true)
}
function Set-Fav($t, [bool]$on) {
  $t.Fav = $on; $t.Heart = [string][char]$(if ($on) { 0xEB52 } else { 0xEB51 }); $t.HeartBrush = if ($on) { $HeartOn } else { $HeartOff }
}

# ---------------------------------------------------------------- Anzeige
function Get-KindIcon([string]$Kind) { [string][char]$(switch ($Kind) { 'Sammlung' { 0xE8B7 } 'Webseite' { 0xE774 } default { 0xE71B } }) }
function Update-Nav {
  $script:NavBusy = $true
  $all = @($Themes.Values)
  $rows = @(
    [pscustomobject]@{ Id = 'all'; Icon = [string][char]0xE80A; Title = 'Alle Themes'; Count = $all.Count; Url = $null }
    [pscustomobject]@{ Id = 'fav'; Icon = [string][char]0xEB51; Title = 'Favoriten'; Count = @($all | Where-Object Fav).Count; Url = $null }
    foreach ($s in $Sources.Values) { $id = $s.Id; [pscustomobject]@{ Id = $id; Icon = Get-KindIcon $s.Kind; Title = $s.Title; Count = @($all | Where-Object { $id -in $_.Src }).Count; Url = $s.Url } })
  $ui.Nav.ItemsSource = $rows
  $ui.Nav.SelectedItem = $rows | Where-Object Id -eq $script:NavId | Select-Object -First 1
  $script:NavBusy = $false
}
function Update-Cards {
  $q = $ui.Search.Text.Trim(); $f = [string]($ui.Chips.Children | Where-Object IsChecked | Select-Object -First 1).Tag; $nav = $script:NavId
  $list = @($Themes.Values | Where-Object {
      ($nav -eq 'all' -or ($nav -eq 'fav' -and $_.Fav) -or $nav -in $_.Src) -and
      (-not $q -or $_.Name.Contains($q, 'OrdinalIgnoreCase') -or "$($_.Author)".Contains($q, 'OrdinalIgnoreCase') -or $q -in $_.Segments) -and
      (-not $f -or $_.Style -eq $f -or ($f -eq '1' -and $_.Lines -eq 1) -or ($f -eq '2' -and $_.Lines -gt 1)) } | Sort-Object Name)
  $script:Shown = $list.Count
  # Ohne PSObject-Huelle, sonst bekommt WPF Aenderungen (Herz, Vorschau) nicht mit
  $plain = [Collections.Generic.List[object]]::new(); foreach ($x in $list) { $plain.Add($x.PSObject.BaseObject) }
  $ui.Cards.ItemsSource = $plain
  $ui.Empty.Visibility = if ($list.Count) { 'Collapsed' } else { 'Visible' }
  $ui.EmptyText.Text = if ($nav -eq 'fav' -and -not $q) { 'Noch keine Favoriten. Ein Klick auf das Herz merkt ein Theme vor.' } else { 'Kein Theme passt zu Suche und Filter.' }
  if ($script:Selected) { $m = $list | Where-Object Id -eq $script:Selected.Id | Select-Object -First 1; if ($m) { $ui.Cards.SelectedItem = $m.PSObject.BaseObject } }
}
function Update-Info {
  $ui.Info.Text = if ($script:Rendering -gt 0) { "$($script:Shown) Themes, $($script:Rendering) Vorschauen in Arbeit" } else { "$($script:Shown) Themes" }
}
function Show-Hero {
  $t = $script:Selected; if (-not $t) { return }
  $ui.HeroName.Text = $t.Name; $ui.HeroAuthor.Text = if ($t.Author -eq 'mitgeliefert') { 'mitgeliefert' } else { "von $($t.Author)" }
  $ui.HeroImg.Source = $t.Image; $ui.Stage.Background = $t.TermBg
  $ui.HeroNote.Visibility = if ($t.Image) { 'Collapsed' } else { 'Visible' }
  $ui.HeroText.Text = if ($t.HasCommand) { 'Dieses Theme führt eigene Befehle aus. Erzeuge die Vorschau nur, wenn du der Quelle vertraust.' } else { $t.Status }
  $ui.BtnAllow.Visibility = if ($t.HasCommand -and -not $t.Image) { 'Visible' } else { 'Collapsed' }
  $ui.HeroColors.ItemsSource = @($t.Colors | ForEach-Object { New-Brush $_ })
  $ui.HeroSegs.Text = if ($t.Segments) { 'Kann anzeigen: ' + ($t.Segments -join ', ') } else { '' }
  $ui.FavIcon.Text = $t.Heart; $ui.FavIcon.Foreground = $t.HeartBrush
}
function Show-Toast([string]$m) {
  $ui.ToastText.Text = $m; $ui.Toast.Visibility = 'Visible'
  if (-not $script:toastTimer) { $script:toastTimer = [Windows.Threading.DispatcherTimer]::new(); $script:toastTimer.Interval = '0:0:4'; $script:toastTimer.Add_Tick({ $ui.Toast.Visibility = 'Collapsed'; $script:toastTimer.Stop() }) }
  $script:toastTimer.Stop(); $script:toastTimer.Start()
}
function Update-Active {
  # Ohne eigene Auswahl gilt das Theme des echten Profils (nur lesen)
  $last = [IO.Path]::Combine($HOME, '.posh_last_theme.txt'); $script:ActiveUrl = ''
  if ([IO.File]::Exists($ActiveFile)) { $a = [IO.File]::ReadAllText($ActiveFile) | ConvertFrom-Json; $script:ActiveUrl = $a.Url; $ui.ActiveName.Text = $a.Name }
  elseif ([IO.File]::Exists($last)) { $script:ActiveUrl = [IO.File]::ReadAllText($last).Trim(); $ui.ActiveName.Text = [IO.Path]::GetFileName($script:ActiveUrl) -replace $ThemePattern, '' }
  else { $ui.ActiveName.Text = 'noch keins gewählt' }
}

# ---------------------------------------------------------------- Aktionen
function Set-ActiveTheme {
  $t = $script:Selected; if (-not $t -or -not $t.File) { return }
  [IO.File]::WriteAllText("$ActiveFile.tmp", (@{ Name = $t.Name; Url = $t.Url; File = $t.File } | ConvertTo-Json)); [IO.File]::Move("$ActiveFile.tmp", $ActiveFile, $true)
  Update-Active; Show-Toast "»$($t.Name)« ist aktiv. Offene Prototyp-Konsolen wechseln beim nächsten Prompt."
}
function Test-ThemeInTerminal {
  $t = $script:Selected; if (-not $t -or -not $t.File) { return }
  if ([IO.File]::ReadAllText($t.File).Contains('POSH_FCB')) { $env:POSH_FCB = 'Sa 18:30  Bayern – Dortmund'; $env:POSH_FCB_MODE = 'next' }   # nur Beispieltext
  $cmd = "oh-my-posh init pwsh --config '$($t.File.Replace("'", "''"))' | Invoke-Expression"
  Start-Process pwsh -ArgumentList '-NoLogo', '-NoProfile', '-NoExit', '-EncodedCommand', ([Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))) -WorkingDirectory $DemoDir
}
function Find-Source {
  $u = $ui.SrcUrl.Text.Trim(); if (-not $u) { return }
  $ui.SrcInfo.Text = 'Suche läuft …'; $ui.FoundList.ItemsSource = $null; $ui.BtnFind.IsEnabled = $false; $ui.BtnImport.IsEnabled = $false
  Start-Job2 'Find-Themes $a' @($u, $null) {
    param($r, $err)
    $ui.BtnFind.IsEnabled = $true
    if ($err -or -not $r) { $ui.SrcInfo.Text = Get-WebErrorText $err; return }
    $script:Found = $r
    $rows = [Collections.Generic.List[object]]::new(); foreach ($i in $r.Items) { $e = [Dynamic.ExpandoObject]::new(); $known = $Themes.Contains($i.Id); $e.Name = $i.Name; $e.Use = $true; $e.Note = if ($known) { 'schon vorhanden' } else { '' }; $e.Theme = $i; $e.Known = $known; $rows.Add($e.PSObject.BaseObject) }
    $new = @($rows | Where-Object { -not $_.Known }).Count
    $ui.FoundList.ItemsSource = $rows
    $ui.SrcInfo.Text = if ($rows.Count) { "$($r.Kind) »$($r.Title)«: $($rows.Count) Themes gefunden, davon $new neu." } else { 'Hier wurden keine Themes gefunden (gesucht wird nach .omp.json, .omp.yaml und .omp.toml).' }
    $ui.BtnImport.IsEnabled = $rows.Count -gt 0
  }
}
function Import-Found {
  $r = $script:Found; $use = @($ui.FoundList.ItemsSource | Where-Object Use); if (-not $use.Count) { return }
  if (-not $Sources.Contains($r.Id)) { $Sources[$r.Id] = [pscustomobject]@{ Id = $r.Id; Title = $r.Title; Kind = $r.Kind; Url = $r.Url } }
  $n = 0; foreach ($e in $use) { if (Add-Theme $e.Theme $r.Id $true) { $n++ }; Request-Preview $Themes[$e.Theme.Id] }
  $script:NavId = $r.Id; $ui.Overlay.Visibility = 'Collapsed'; Save-Library; Update-Nav; Update-Cards; Show-Toast "$n neue Themes übernommen."
}
function Search-AllSources {
  $todo = @($Sources.Values | Where-Object Url); $script:ScanLeft = $todo.Count; $script:ScanNew = 0; $script:ScanFail = 0
  if (-not $todo.Count) { return }
  $ui.BtnScan.IsEnabled = $false
  foreach ($s in $todo) {
    Start-Job2 '$e = ""; try { $r = Find-Themes $a } catch { $r = $null; $e = "$_" }; @{ Src = $b; R = $r; E = $e }' @($s.Url, $s.Id) {
      param($x, $err)
      $script:ScanLeft--
      if ($x -and -not $Sources.Contains($x.Src)) { }  # inzwischen entfernt
      elseif ($x -and $x.R) { foreach ($i in $x.R.Items) { if (Add-Theme $i $x.Src (-not $script:FirstRun)) { $script:ScanNew++ }; Request-Preview $Themes[$i.Id] } } else { $script:ScanFail++; $script:LastError = "$err $($x.E)" }
      if ($script:ScanLeft -eq 0) {
        $ui.BtnScan.IsEnabled = $true; $script:FirstRun = $false; Save-Library; Update-Nav; Update-Cards
        $m = if ($script:ScanNew) { "$($script:ScanNew) neue Themes gefunden." } else { 'Keine neuen Themes.' }
        if ($script:ScanFail) { $m += " $($script:ScanFail) Quellen waren nicht erreichbar." }
        Show-Toast $m
      }
    }
  }
}

# ---------------------------------------------------------------- Quellen verwalten
$SrcRows = [ordered]@{}; $Checks = @{}; $script:AskId = ''
function Get-StateBrush([string]$State) {
  $c = if ($script:Mode -eq 'Light') { @{ ok = '#1B7F3F'; warnung = '#8A5A00'; fehler = '#B00D27' } } else { @{ ok = '#5BD08A'; warnung = '#F0B44C'; fehler = '#FF7A8A' } }
  if ($c[$State]) { New-Brush $c[$State] } else { $script:HeartOff }
}
# Was passiert beim Entfernen? Themes aus weiteren Quellen, Favoriten und das aktive Theme bleiben.
function Get-RemovePlan([string]$Id) {
  $only = @($Themes.Values | Where-Object { $Id -in $_.Src -and @($_.Src).Count -eq 1 })
  $keep = @($only | Where-Object { $_.Fav -or $_.Url -eq $script:ActiveUrl }); $kid = @($keep.Id)
  @{ Go = @($only | Where-Object { $_.Id -notin $kid }); Keep = $keep }
}
function Update-SourceRow([string]$Id) {
  $e = $SrcRows[$Id]; $s = $Sources[$Id]; if (-not $e -or -not $s) { return }
  $n = @($Themes.Values | Where-Object { $Id -in $_.Src }).Count; $c = $Checks[$Id]; $ask = $script:AskId -eq $Id
  $e.CountText = if ($n -eq 1) { '1 Theme' } else { "$n Themes" }
  $e.Idle = -not ($c -and $c.State -eq 'laeuft')
  $e.Status = if ($c) { $c.Text } else { '' }; $e.StatusBrush = Get-StateBrush $c.State
  $e.StatusIcon = [string][char]$(switch ($c.State) { 'ok' { 0xE73E } 'warnung' { 0xE7BA } 'fehler' { 0xEA39 } default { 0xE72C } })
  $e.Tip = if ($c.Gone) { "Nicht mehr da:`n" + ($c.Gone -join "`n") } else { $null }
  $e.StatusVis = if ($c -and -not $ask) { 'Visible' } else { 'Collapsed' }; $e.AskVis = if ($ask) { 'Visible' } else { 'Collapsed' }; $e.BtnVis = if ($ask) { 'Collapsed' } else { 'Visible' }
  if ($ask) {
    $p = Get-RemovePlan $Id; $g = $p.Go.Count; $k = $p.Keep.Count
    $e.AskText = $(if ($g -eq 1) { '1 Theme verschwindet aus der Übersicht.' } elseif ($g) { "$g Themes verschwinden aus der Übersicht." } else { 'Es verschwindet kein Theme.' }) + $(if ($k -eq 1) { ' 1 Favorit oder aktives Theme bleibt.' } elseif ($k) { " $k Favoriten oder aktive Themes bleiben." } else { '' })
  }
}
function Show-Manage {
  $script:AskId = ''; $SrcRows.Clear(); $list = [Collections.Generic.List[object]]::new()
  foreach ($s in $Sources.Values) {
    $e = [Dynamic.ExpandoObject]::new(); $e.Id = $s.Id; $e.Title = $s.Title; $e.Icon = Get-KindIcon $s.Kind
    $e.Url = if ($s.Url) { $s.Url } elseif ($s.Id -eq 'own') { 'Mit dem Theme-Manager mitgeliefert, bleibt immer erhalten' } else { 'Aus deinem bisherigen Profil übernommen, bleibt immer erhalten' }
    $e.RmVis = if ($s.Id -in 'mine', 'own') { 'Hidden' } else { 'Visible' }; $e.AskText = ''
    $SrcRows[$s.Id] = $e; Update-SourceRow $s.Id; $list.Add($e.PSObject.BaseObject)
  }
  $ui.SrcList.ItemsSource = $list; $ui.Manage.Visibility = 'Visible'; [void]$ui.BtnManageClose.Focus()
}
function Start-SourceCheck([string]$Id) {
  $s = $Sources[$Id]; if (-not $s -or $Checks[$Id].State -eq 'laeuft') { return }
  $known = @($Themes.Values | Where-Object { $Id -in $_.Src } | ForEach-Object { [pscustomobject]@{ Id = $_.Id; Name = $_.Name; Url = $_.Url } })
  $Checks[$Id] = @{ State = 'laeuft'; Text = 'Wird geprüft …' }; Update-SourceRow $Id; $ui.BtnCheckAll.IsEnabled = $false
  $a = [pscustomobject]@{ Id = $Id; Kind = $s.Kind; Url = $s.Url; Known = $known; All = [string[]]@($Themes.Keys) }
  Start-Job2 'try { Test-Source $a $a.Known $a.All } catch { @{ Id = $a.Id; State = "fehler"; Text = "Prüfung fehlgeschlagen: $_" } }' @($a, $null) {
    param($r, $err)
    if ($r -and $Sources.Contains($r.Id)) { $Checks[$r.Id] = $r; Update-SourceRow $r.Id }
    $ui.BtnCheckAll.IsEnabled = -not @($Checks.Values | Where-Object { $_.State -eq 'laeuft' }).Count
  }
}
function Remove-Source([string]$Id) {
  $s = $Sources[$Id]; if (-not $s -or $Id -in 'mine', 'own') { return }
  $p = Get-RemovePlan $Id
  foreach ($t in $p.Go) { $Themes.Remove($t.Id) }
  foreach ($t in $Themes.Values) { if ($Id -in $t.Src) { $t.Src = @($t.Src | Where-Object { $_ -ne $Id }) } }
  $Sources.Remove($Id); $Checks.Remove($Id); if ($script:NavId -eq $Id) { $script:NavId = 'all' }
  if ($script:Selected -and -not $Themes.Contains($script:Selected.Id)) { $script:Selected = $null }
  $ui.BtnCheckAll.IsEnabled = -not @($Checks.Values | Where-Object { $_.State -eq 'laeuft' }).Count
  Save-Library; Update-Nav; Update-Cards; if (-not $script:Selected) { $ui.Cards.SelectedIndex = 0 }
  Show-Manage; Show-Toast "»$($s.Title)« ist entfernt."
}

# ---------------------------------------------------------------- Ereignisse
$ui.BtnManage.Add_Click({ Show-Manage }); $ui.BtnManageClose.Add_Click({ $ui.Manage.Visibility = 'Collapsed' })
$ui.BtnCheckAll.Add_Click({ foreach ($id in @($Sources.Keys)) { Start-SourceCheck $id } })
$ui.SrcList.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler] { param($s, $e)
    $id = $e.OriginalSource.DataContext.Id; if (-not $id) { return }
    switch ($e.OriginalSource.Tag) {
      'check' { Start-SourceCheck $id }
      'rm' { $old = $script:AskId; $script:AskId = $id; if ($old) { Update-SourceRow $old }; Update-SourceRow $id }
      'no' { $script:AskId = ''; Update-SourceRow $id }
      'yes' { Remove-Source $id }
    } })
$ui.Nav.Add_SelectionChanged({ if (-not $script:NavBusy -and $ui.Nav.SelectedItem) { $script:NavId = $ui.Nav.SelectedItem.Id; Update-Cards } })
$ui.Cards.Add_SelectionChanged({ if ($ui.Cards.SelectedItem) { $script:Selected = $Themes[$ui.Cards.SelectedItem.Id]; Show-Hero } })
$ui.Cards.Add_MouseDoubleClick({ param($s, $e) if ($e.OriginalSource.DataContext -and $e.OriginalSource.Tag -ne 'fav') { Test-ThemeInTerminal } })
$toggleFav = { param($t) Set-Fav $t (-not $t.Fav); Save-Library; Update-Nav; if ($script:Selected -and $script:Selected.Id -eq $t.Id) { Show-Hero } }
$ui.Cards.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler] { param($s, $e) if ($e.OriginalSource.Tag -eq 'fav') { & $toggleFav $Themes[$e.OriginalSource.DataContext.Id] } })
$ui.Cards.Add_SizeChanged({ $c = [Math]::Max(2, [Math]::Floor($ui.Cards.ActualWidth / 340)); $f = { param($v) for ($i = 0; $i -lt [Windows.Media.VisualTreeHelper]::GetChildrenCount($v); $i++) { $k = [Windows.Media.VisualTreeHelper]::GetChild($v, $i); if ($k -is [Windows.Controls.Primitives.UniformGrid]) { return $k }; $r = & $f $k; if ($r) { return $r } } }; $g = & $f $ui.Cards; if ($g) { $g.Columns = $c } })
$ui.Search.Add_TextChanged({ $ui.SearchHint.Visibility = if ($ui.Search.Text) { 'Collapsed' } else { 'Visible' }; Update-Cards })
foreach ($c in $ui.Chips.Children) { $c.Add_Checked({ Update-Cards }) }
$ui.BtnFav.Add_Click({ if ($script:Selected) { & $toggleFav $script:Selected } })
$ui.BtnApply.Add_Click({ Set-ActiveTheme }); $ui.BtnTry.Add_Click({ Test-ThemeInTerminal })
$ui.BtnAllow.Add_Click({ if ($script:Selected) { Request-Preview $script:Selected $true; $ui.HeroText.Text = 'Vorschau wird erzeugt …' } })
$openAdd = { $ui.Overlay.Visibility = 'Visible'; $ui.SrcInfo.Text = 'Beispiel: https://github.com/JanDeDobbeleer/oh-my-posh'; $ui.FoundList.ItemsSource = $null; $ui.BtnImport.IsEnabled = $false; [void]$ui.SrcUrl.Focus(); $ui.SrcUrl.SelectAll() }
$ui.BtnAdd.Add_Click($openAdd); $ui.BtnScan.Add_Click({ Search-AllSources })
$ui.BtnFind.Add_Click({ Find-Source }); $ui.SrcUrl.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { Find-Source } })
$ui.BtnImport.Add_Click({ Import-Found }); $ui.BtnCancel.Add_Click({ $ui.Overlay.Visibility = 'Collapsed' })
$ui.BtnAll.Add_Click({ foreach ($e in $ui.FoundList.ItemsSource) { $e.Use = $true } }); $ui.BtnNone.Add_Click({ foreach ($e in $ui.FoundList.ItemsSource) { $e.Use = $false } })
$ui.BtnMode.Add_Click({ Set-Mode $(if ($script:Mode -eq 'Light') { 'Dark' } else { 'Light' }) })
$ui.CapMin.Add_Click({ $win.WindowState = 'Minimized' }); $ui.CapClose.Add_Click({ $win.Close() })
$ui.CapMax.Add_Click({ $win.WindowState = if ($win.WindowState -eq 'Maximized') { 'Normal' } else { 'Maximized' } })
$win.Add_StateChanged({ $ui.Root.Margin = if ($win.WindowState -eq 'Maximized') { '7' } else { '0' } })
$win.Add_PreviewKeyDown({ param($s, $e)
    if ($e.Key -eq 'Escape') { $ui.Overlay.Visibility = 'Collapsed'; $ui.Manage.Visibility = 'Collapsed' }
    elseif ($e.Key -eq 'F' -and [Windows.Input.Keyboard]::Modifiers -eq 'Control') { [void]$ui.Search.Focus(); $e.Handled = $true }
  })
$win.Add_Closed({ $timer.Stop(); foreach ($j in @($jobs)) { try { [void]$j.PS.BeginStop($null, $null) } catch {} } })

# ---------------------------------------------------------------- Laden
$script:FirstRun = $false
if ([IO.File]::Exists($LibFile)) {
  $l = [IO.File]::ReadAllText($LibFile) | ConvertFrom-Json
  foreach ($s in $l.Sources) { $Sources[$s.Id] = $s }
  foreach ($t in $l.Themes) { [void](Add-Theme $t $t.Src[0] $false); $Themes[$t.Id].Src = @($t.Src); if ($t.Fav) { Set-Fav $Themes[$t.Id] $true } }
} else {
  # Erststart: vorhandene Sammlung NUR LESEN, dazu das offizielle Repo als erste Quelle
  $script:FirstRun = $true
  $Sources['mine'] = [pscustomobject]@{ Id = 'mine'; Title = 'Meine Sammlung'; Kind = 'Sammlung'; Url = $null }
  $old = 'C:\_posh\.omp_custom_themes.json'
  if ([IO.File]::Exists($old)) { foreach ($t in ([IO.File]::ReadAllText($old) | ConvertFrom-Json)) { $a = if ($t.Url -match 'githubusercontent\.com/([^/]+)/') { $Matches[1] } else { 'lokal' }; [void](Add-Theme (New-ThemeItem $t.Name $t.Url $a) 'mine' $false) } }
  $off = 'https://github.com/JanDeDobbeleer/oh-my-posh'; $oid = Get-TextHash $off
  $Sources[$oid] = [pscustomobject]@{ Id = $oid; Title = 'oh-my-posh (offiziell)'; Kind = 'GitHub-Repo'; Url = $off }
}
# Mitgelieferte Themes: neue aufnehmen, nicht mehr vorhandene streichen
$own = @(Get-OwnThemes)
foreach ($t in @($Themes.Values | Where-Object { 'own' -in $_.Src })) { if ($t.Id -notin $own.Id) { $Themes.Remove($t.Id) } }
if ($own.Count) {
  $newOwn = -not $Sources.Contains('own'); if ($newOwn) { $Sources.Insert(@($Sources.Keys).IndexOf('mine') + 1, 'own', [pscustomobject]@{ Id = 'own'; Title = 'Eigene Themes'; Kind = 'Sammlung'; Url = $null }) }
  foreach ($t in $own) { if (Add-Theme $t 'own' $true) { $newOwn = $true } }
  if ($newOwn -and -not $script:FirstRun) { Save-Library }
}
if (-not $Mode) { $Mode = if ((Get-ItemPropertyValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' AppsUseLightTheme -ErrorAction Ignore) -eq 1) { 'Light' } else { 'Dark' } }
Set-Mode $Mode; Update-Active
# Themes ohne Quelle (nach dem Entfernen behalten) fallen weg, sobald sie weder Favorit noch aktiv sind
foreach ($t in @($Themes.Values)) { if (-not @($t.Src | Where-Object { $_ }).Count -and -not $t.Fav -and $t.Url -ne $script:ActiveUrl) { $Themes.Remove($t.Id) } }
Update-Nav; Update-Cards
$first = $Themes.Values | Where-Object Url -eq $script:ActiveUrl | Select-Object -First 1
if ($first) { $script:Selected = $first; $ui.Cards.SelectedItem = $first.PSObject.BaseObject; Show-Hero } else { $ui.Cards.SelectedIndex = 0 }
$win.Add_ContentRendered({
    $timer.Start()
    foreach ($t in @($Themes.Values)) { Request-Preview $t }
    if ($script:FirstRun) { Search-AllSources }
    if ($Shot) { . ([IO.Path]::Combine($PSScriptRoot, $ShotScript)) }
  })
# mythemes startet mit versteckter Konsole; Windows wendet das "versteckt" auf das erste
# Fenster des Prozesses an. Ein leeres Hilfsfenster faengt das ab.
$dummy = [Windows.Window]@{ Width = 1; Height = 1; Left = -9999; Top = -9999; WindowStartupLocation = 'Manual'; WindowStyle = 'None'; ShowInTaskbar = $false; ShowActivated = $false }
$dummy.Show(); $dummy.Close()
[void]$win.ShowDialog()
$pool.Close()
