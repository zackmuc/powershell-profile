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
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><StackPanel><TextBlock Text="{Binding Head}" Visibility="{Binding HeadVis}" FontSize="12" Foreground="{DynamicResource Dim}" Margin="10,14,0,6"/><Border x:Name="b" CornerRadius="8" Padding="10,8" Background="Transparent"><ContentPresenter/></Border></StackPanel><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource Panel}"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource Control}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="CardItem" TargetType="ListBoxItem"><Setter Property="Foreground" Value="{DynamicResource Fg}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="HorizontalContentAlignment" Value="Stretch"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/><Setter Property="Margin" Value="0,0,14,14"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><Border x:Name="b" CornerRadius="12" BorderThickness="2" BorderBrush="Transparent" Background="{DynamicResource Panel}"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource Control}"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <DataTemplate x:Key="Swatch"><Ellipse Width="11" Height="11" Margin="0,0,4,0" Fill="{Binding}" Stroke="{DynamicResource Control2}" StrokeThickness="1"/></DataTemplate>
  <DataTemplate x:Key="Card"><StackPanel Margin="8,8,8,10">
    <Border Height="92" CornerRadius="7" Background="{Binding TermBg}" Padding="14,0,0,0" ClipToBounds="True"><Grid>
      <Image Source="{Binding Image}" Width="{Binding CardW}" Height="{Binding CardH}" HorizontalAlignment="Left" VerticalAlignment="Center"/>
      <TextBlock Text="{Binding Status}" Foreground="#9AA0AA" FontSize="12" VerticalAlignment="Center" HorizontalAlignment="Center" Margin="0,0,14,0" TextWrapping="Wrap" TextAlignment="Center"/></Grid></Border>
    <Grid Margin="6,10,0,0"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <StackPanel><StackPanel Orientation="Horizontal"><TextBlock Text="{Binding Name}" FontWeight="SemiBold" TextTrimming="CharacterEllipsis" MaxWidth="210"/><TextBlock Text="{Binding Badge}" Foreground="{DynamicResource AccentText}" FontSize="12" FontWeight="SemiBold" Margin="8,0,0,0" VerticalAlignment="Center"/></StackPanel>
        <TextBlock Text="{Binding AuthorText}" FontSize="12" Foreground="{DynamicResource Dim}" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/></StackPanel>
      <Button Grid.Column="1" Style="{StaticResource Ghost}" Tag="fav" ToolTip="{DynamicResource t_fav}" VerticalAlignment="Center"><TextBlock Style="{StaticResource Icon}" Text="{Binding Heart}" Foreground="{Binding HeartBrush}"/></Button></Grid></StackPanel></DataTemplate>
  <DataTemplate x:Key="Nav"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="28"/><ColumnDefinition/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Icon}" Text="{Binding Icon}" Foreground="{DynamicResource Dim}"/><TextBlock Grid.Column="1" Text="{Binding Title}" TextTrimming="CharacterEllipsis" ToolTip="{Binding Tip}"/><TextBlock Grid.Column="2" Text="{Binding Count}" Style="{StaticResource DimText}" FontSize="12" Margin="8,0,0,0"/><Button Grid.Column="3" Tag="copy" Padding="4,0" Height="20" Margin="6,0,-4,0" ToolTip="{Binding CopyTip}" AutomationProperties.Name="{DynamicResource t_copyUrl}"><Button.Style><Style TargetType="Button" BasedOn="{StaticResource Ghost}"><Setter Property="Visibility" Value="Collapsed"/><Style.Triggers><MultiDataTrigger><MultiDataTrigger.Conditions><Condition Binding="{Binding RelativeSource={RelativeSource AncestorType=ListBoxItem}, Path=IsMouseOver}" Value="True"/><Condition Binding="{Binding CanCopy}" Value="True"/></MultiDataTrigger.Conditions><Setter Property="Visibility" Value="Visible"/></MultiDataTrigger></Style.Triggers></Style></Button.Style><TextBlock Style="{StaticResource Icon}" FontSize="12" Text="&#xE8C8;"/></Button></Grid></DataTemplate>
  <DataTemplate x:Key="Found"><CheckBox IsChecked="{Binding Use, Mode=TwoWay}" Foreground="{DynamicResource Fg}" Margin="4,5" VerticalContentAlignment="Center"><StackPanel Orientation="Horizontal" Margin="4,0,0,0"><TextBlock Text="{Binding Name}"/><TextBlock Text="{Binding Note}" Foreground="{DynamicResource Dim}" FontSize="12" Margin="8,0,0,0" VerticalAlignment="Center"/></StackPanel></CheckBox></DataTemplate>
  <DataTemplate x:Key="SourceRow"><Border CornerRadius="10" Background="{DynamicResource Bg}" Padding="14,12" Margin="0,0,8,8"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="34"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <TextBlock Style="{StaticResource Icon}" Text="{Binding Icon}" Foreground="{DynamicResource Dim}" VerticalAlignment="Top" Margin="0,3,0,0"/>
    <StackPanel Grid.Column="1" Margin="0,0,12,0">
      <StackPanel Orientation="Horizontal"><TextBlock Text="{Binding Title}" FontWeight="SemiBold" TextTrimming="CharacterEllipsis" MaxWidth="330"/><TextBlock Text="{Binding CountText}" Style="{StaticResource DimText}" FontSize="12" Margin="10,1,0,0"/></StackPanel>
      <DockPanel Margin="0,2,0,0"><Button DockPanel.Dock="Right" Tag="copy" Style="{StaticResource Ghost}" Padding="6,1" Margin="6,0,0,0" ToolTip="{DynamicResource t_copyUrl}" AutomationProperties.Name="{DynamicResource t_copyUrl}" Visibility="{Binding CopyVis}"><TextBlock Style="{StaticResource Icon}" FontSize="12" Text="&#xE8C8;"/></Button><TextBlock Text="{Binding Url}" ToolTip="{Binding Url}" FontSize="12" Foreground="{DynamicResource Dim}" TextTrimming="CharacterEllipsis" VerticalAlignment="Center"/></DockPanel>
      <StackPanel Visibility="{Binding StatusVis}" Margin="0,8,0,0"><DockPanel><TextBlock Style="{StaticResource Icon}" FontSize="13" Text="{Binding StatusIcon}" Foreground="{Binding StatusBrush}" VerticalAlignment="Top" Margin="0,3,8,0"/><TextBlock Text="{Binding Status}" ToolTip="{Binding Tip}" FontSize="13" TextWrapping="Wrap"/></DockPanel><Button Tag="gone" Content="{Binding GoneText}" Visibility="{Binding GoneVis}" Padding="12,6" Margin="0,8,0,0" HorizontalAlignment="Left"/></StackPanel>
      <TextBlock Text="{Binding AskText}" Visibility="{Binding AskVis}" FontSize="13" TextWrapping="Wrap" Margin="0,8,0,0"/></StackPanel>
    <StackPanel Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center" Visibility="{Binding BtnVis}"><Button Tag="check" Content="{DynamicResource t_check}" Padding="12,6" IsEnabled="{Binding Idle}"/><Button Tag="rm" Style="{StaticResource Ghost}" ToolTip="{DynamicResource t_rmSource}" AutomationProperties.Name="{DynamicResource t_rmSource}" Margin="4,0,0,0" Visibility="{Binding RmVis}"><TextBlock Style="{StaticResource Icon}" Text="&#xE74D;"/></Button></StackPanel>
    <StackPanel Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center" Visibility="{Binding AskVis}"><Button Tag="no" Content="{DynamicResource t_keep}" Padding="12,6" Margin="0,0,6,0"/><Button Tag="yes" Style="{StaticResource Primary}" Content="{DynamicResource t_remove}" Padding="12,6"/></StackPanel></Grid></Border></DataTemplate>
 </Window.Resources>
 <Grid x:Name="Root" Background="{DynamicResource Bg}">
  <Grid.ColumnDefinitions><ColumnDefinition Width="256"/><ColumnDefinition/></Grid.ColumnDefinitions>
  <Border Background="{DynamicResource Side}"><DockPanel Margin="14,12,14,14" LastChildFill="True">
    <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="8,2,0,20"><Border Width="28" Height="28" CornerRadius="8" Background="{DynamicResource Accent}"><TextBlock Text="❯" Foreground="{DynamicResource OnAccent}" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><TextBlock Text="Posh Themes" FontSize="16" FontWeight="SemiBold" VerticalAlignment="Center" Margin="10,0,0,0"/></StackPanel>
    <StackPanel DockPanel.Dock="Bottom"><Button x:Name="BtnAdd" HorizontalContentAlignment="Left" Margin="0,0,0,8"><StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE710;" Margin="0,0,10,0"/><TextBlock Text="{DynamicResource t_addSource}"/></StackPanel></Button>
      <Button x:Name="BtnManage" Style="{StaticResource Ghost}" Padding="14,8" HorizontalContentAlignment="Left"><StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE713;" Margin="0,0,10,0"/><TextBlock Text="{DynamicResource t_manage}"/></StackPanel></Button>
      <Button x:Name="BtnScan" Style="{StaticResource Ghost}" Padding="14,8" HorizontalContentAlignment="Left"><StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE72C;" Margin="0,0,10,0"/><TextBlock Text="{DynamicResource t_scan}"/></StackPanel></Button>
      <Button x:Name="BtnUpdate" Style="{StaticResource Ghost}" Padding="14,8" HorizontalContentAlignment="Left" ToolTip="{DynamicResource t_updateTip}"><StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE895;" Margin="0,0,10,0"/><TextBlock x:Name="UpdateText" Text="{DynamicResource t_update}"/></StackPanel></Button>
      <Border Height="1" Background="{DynamicResource Control}" Margin="0,12"/><TextBlock Text="{DynamicResource t_active}" FontSize="12" Style="{StaticResource DimText}" Margin="8,0"/><TextBlock x:Name="ActiveName" FontWeight="SemiBold" Margin="8,2,8,0" TextTrimming="CharacterEllipsis"/></StackPanel>
    <ListBox x:Name="Nav" Background="Transparent" BorderThickness="0" ItemTemplate="{StaticResource Nav}" ItemContainerStyle="{StaticResource NavItem}" ScrollViewer.HorizontalScrollBarVisibility="Disabled"/>
  </DockPanel></Border>
  <Grid Grid.Column="1" Margin="28,8,14,0"><Grid.RowDefinitions><RowDefinition Height="44"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition/></Grid.RowDefinitions>
    <Border Background="{DynamicResource Panel}" CornerRadius="8" Width="400" Height="36" HorizontalAlignment="Left" shell:WindowChrome.IsHitTestVisibleInChrome="True"><Grid><TextBlock Style="{StaticResource Icon}" Text="&#xE721;" Foreground="{DynamicResource Dim}" Margin="12,0,0,0" HorizontalAlignment="Left"/><TextBlock x:Name="SearchHint" Text="{DynamicResource t_search}" Style="{StaticResource DimText}" Margin="40,0,0,0" IsHitTestVisible="False"/><TextBox x:Name="Search" Style="{StaticResource Field}" Margin="37,0,10,0"/></Grid></Border>
    <Grid Grid.Row="1" Margin="0,14,14,0" x:Name="Hero"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <Border x:Name="Stage" CornerRadius="12" Background="#151515" Padding="26,0" Height="150"><Grid>
        <Viewbox x:Name="HeroBox" Stretch="Uniform" StretchDirection="Both" HorizontalAlignment="Left" MaxHeight="112"><Image x:Name="HeroImg" Stretch="None"/></Viewbox>
        <StackPanel x:Name="HeroNote" VerticalAlignment="Center" HorizontalAlignment="Center"><TextBlock x:Name="HeroText" Foreground="#B9BEC8" HorizontalAlignment="Center" TextWrapping="Wrap"/><Button x:Name="BtnAllow" Content="{DynamicResource t_allow}" Margin="0,12,0,0" HorizontalAlignment="Center"/></StackPanel></Grid></Border>
      <Grid Grid.Row="1" Margin="0,16,0,0"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <StackPanel><StackPanel Orientation="Horizontal"><TextBlock x:Name="HeroName" FontSize="26" FontWeight="SemiBold" FontFamily="Segoe UI Variable Display, Segoe UI"/><TextBlock x:Name="HeroAuthor" Style="{StaticResource DimText}" Margin="12,8,0,0"/><ItemsControl x:Name="HeroColors" ItemTemplate="{StaticResource Swatch}" Margin="16,9,0,0" VerticalAlignment="Center"><ItemsControl.ItemsPanel><ItemsPanelTemplate><StackPanel Orientation="Horizontal"/></ItemsPanelTemplate></ItemsControl.ItemsPanel></ItemsControl></StackPanel>
          <TextBlock x:Name="HeroSegs" Style="{StaticResource DimText}" Margin="0,4,20,0" TextTrimming="CharacterEllipsis" HorizontalAlignment="Left"/><ScrollViewer x:Name="CmdScroll" MaxHeight="160" VerticalScrollBarVisibility="Auto" Focusable="False"><TextBlock x:Name="CmdWarn" Foreground="{DynamicResource AccentText}" FontSize="12.5" FontFamily="FiraCode Nerd Font Mono, Cascadia Mono, Consolas" TextWrapping="Wrap" Margin="0,8,20,0" Visibility="Collapsed"/></ScrollViewer></StackPanel>
        <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center"><Button x:Name="BtnFav" Style="{StaticResource Ghost}" ToolTip="{DynamicResource t_fav}" Padding="10,8" Margin="0,0,4,0"><TextBlock x:Name="FavIcon" Style="{StaticResource Icon}" FontSize="18"/></Button><Button x:Name="BtnRemove" Style="{StaticResource Ghost}" ToolTip="{DynamicResource t_rmTheme}" AutomationProperties.Name="{DynamicResource t_rmTheme}" Padding="10,8" Margin="0,0,8,0"><TextBlock Style="{StaticResource Icon}" FontSize="17" Text="&#xE74D;"/></Button><Button x:Name="BtnPurge" Margin="0,0,8,0" Visibility="Collapsed"><TextBlock x:Name="PurgeText"/></Button><Button x:Name="BtnRestore" Style="{StaticResource Primary}" Padding="22,8" Visibility="Collapsed"><TextBlock Text="{DynamicResource t_restore}"/></Button><Button x:Name="BtnTry" Margin="0,0,8,0" ToolTip="{DynamicResource t_tryTip}"><TextBlock x:Name="TryText" Text="{DynamicResource t_try}"/></Button><Button x:Name="BtnApply" Style="{StaticResource Primary}" Padding="22,8"><TextBlock x:Name="ApplyText" Text="{DynamicResource t_apply}"/></Button></StackPanel></Grid></Grid>
    <Grid Grid.Row="2" Margin="0,22,14,12"><StackPanel x:Name="Chips" Orientation="Horizontal" Margin="-12,0,0,0">
        <RadioButton Style="{StaticResource Chip}" GroupName="f" Content="{DynamicResource t_all}" Tag="" IsChecked="True" Margin="12,0,6,0"/><RadioButton Style="{StaticResource Chip}" GroupName="f" Content="Powerline" Tag="Powerline"/><RadioButton Style="{StaticResource Chip}" GroupName="f" Content="Minimal" Tag="Minimal"/><RadioButton Style="{StaticResource Chip}" GroupName="f" Content="{DynamicResource t_oneLine}" Tag="1"/><RadioButton Style="{StaticResource Chip}" GroupName="f" Content="{DynamicResource t_multiLine}" Tag="2"/></StackPanel>
      <TextBlock x:Name="Info" Style="{StaticResource DimText}" HorizontalAlignment="Right"/></Grid>
    <ListBox x:Name="Cards" Grid.Row="3" Background="Transparent" BorderThickness="0" ItemTemplate="{StaticResource Card}" ItemContainerStyle="{StaticResource CardItem}" ScrollViewer.HorizontalScrollBarVisibility="Disabled" ScrollViewer.CanContentScroll="False"><ListBox.ItemsPanel><ItemsPanelTemplate><UniformGrid Columns="3" VerticalAlignment="Top"/></ItemsPanelTemplate></ListBox.ItemsPanel></ListBox>
    <StackPanel x:Name="Empty" Grid.Row="3" VerticalAlignment="Center" HorizontalAlignment="Center" Visibility="Collapsed"><TextBlock x:Name="EmptyText" Style="{StaticResource DimText}" HorizontalAlignment="Center"/></StackPanel>
  </Grid>
  <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Height="34"><RadioButton x:Name="LangDe" Style="{StaticResource Chip}" GroupName="lang" Content="DE" ToolTip="Deutsch" Margin="0,4,0,0" FontSize="12" Focusable="False" shell:WindowChrome.IsHitTestVisibleInChrome="True"/><RadioButton x:Name="LangEn" Style="{StaticResource Chip}" GroupName="lang" Content="EN" ToolTip="English" Margin="0,4,10,0" FontSize="12" Focusable="False" shell:WindowChrome.IsHitTestVisibleInChrome="True"/><Button x:Name="BtnMode" Style="{StaticResource Caption}" Content="&#xE706;" ToolTip="{DynamicResource t_mode}"/><Button x:Name="CapMin" Style="{StaticResource Caption}" Content="&#xE921;"/><Button x:Name="CapMax" Style="{StaticResource Caption}" Content="&#xE922;"/><Button x:Name="CapClose" Style="{StaticResource Caption}" Content="&#xE8BB;"/></StackPanel>
  <Grid x:Name="Manage" Grid.ColumnSpan="2" Visibility="Collapsed"><Rectangle Fill="#000000" Opacity="0.6"/>
   <Border Background="{DynamicResource Side}" CornerRadius="16" Width="760" VerticalAlignment="Center" HorizontalAlignment="Center" Padding="28,24"><StackPanel>
     <TextBlock Text="{DynamicResource t_manage}" FontSize="22" FontWeight="SemiBold" FontFamily="Segoe UI Variable Display, Segoe UI"/>
     <TextBlock Style="{StaticResource DimText}" TextWrapping="Wrap" Margin="0,6,0,16" Text="{DynamicResource t_manageHelp}"/>
     <ItemsControl x:Name="SrcList" ItemTemplate="{StaticResource SourceRow}" Focusable="False"><ItemsControl.Template><ControlTemplate TargetType="ItemsControl"><ScrollViewer VerticalScrollBarVisibility="Auto" MaxHeight="430" Focusable="False"><ItemsPresenter/></ScrollViewer></ControlTemplate></ItemsControl.Template></ItemsControl>
     <Grid Margin="0,12,0,0"><Button x:Name="BtnCheckAll" Content="{DynamicResource t_checkAll}" HorizontalAlignment="Left"/><Button x:Name="BtnManageClose" Style="{StaticResource Primary}" Content="{DynamicResource t_done}" HorizontalAlignment="Right"/></Grid>
   </StackPanel></Border></Grid>
  <Border x:Name="Toast" Grid.Column="1" VerticalAlignment="Bottom" HorizontalAlignment="Center" Margin="0,0,0,24" CornerRadius="10" Padding="18,11" Background="{DynamicResource Fg}" Visibility="Collapsed"><TextBlock x:Name="ToastText" Foreground="{DynamicResource Bg}" TextWrapping="Wrap" MaxWidth="760"/></Border>
  <Grid x:Name="Overlay" Grid.ColumnSpan="2" Visibility="Collapsed"><Rectangle Fill="#000000" Opacity="0.6"/>
   <Border Background="{DynamicResource Side}" CornerRadius="16" Width="660" VerticalAlignment="Center" HorizontalAlignment="Center" Padding="28,24"><StackPanel>
     <TextBlock Text="{DynamicResource t_addTitle}" FontSize="22" FontWeight="SemiBold" FontFamily="Segoe UI Variable Display, Segoe UI"/>
     <TextBlock Style="{StaticResource DimText}" TextWrapping="Wrap" Margin="0,6,0,16" Text="{DynamicResource t_addHelp}"/>
     <Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><Border Background="{DynamicResource Control}" CornerRadius="8" Height="40"><TextBox x:Name="SrcUrl" Style="{StaticResource Field}" Margin="10,0"/></Border><Button x:Name="BtnFind" Grid.Column="1" Style="{StaticResource Primary}" Margin="8,0,0,0" Content="{DynamicResource t_find}"/></Grid>
     <TextBlock x:Name="SrcInfo" TextWrapping="Wrap" Margin="0,16,0,8"/>
     <ListBox x:Name="FoundList" Height="290" Background="{DynamicResource Panel}" BorderThickness="0" Padding="8" ItemTemplate="{StaticResource Found}" ScrollViewer.HorizontalScrollBarVisibility="Disabled" ScrollViewer.CanContentScroll="False"><ListBox.ItemContainerStyle><Style TargetType="ListBoxItem"><Setter Property="Focusable" Value="False"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><ContentPresenter/></ControlTemplate></Setter.Value></Setter></Style></ListBox.ItemContainerStyle><ListBox.ItemsPanel><ItemsPanelTemplate><UniformGrid Columns="2" VerticalAlignment="Top"/></ItemsPanelTemplate></ListBox.ItemsPanel></ListBox>
     <Grid Margin="0,18,0,0"><StackPanel Orientation="Horizontal"><Button x:Name="BtnAll" Style="{StaticResource Ghost}" Content="{DynamicResource t_all}"/><Button x:Name="BtnNone" Style="{StaticResource Ghost}" Content="{DynamicResource t_none}"/></StackPanel><StackPanel Orientation="Horizontal" HorizontalAlignment="Right"><Button x:Name="BtnCancel" Content="{DynamicResource t_cancel}" Margin="0,0,8,0"/><Button x:Name="BtnImport" Style="{StaticResource Primary}" Content="{DynamicResource t_import}"/></StackPanel></Grid>
   </StackPanel></Border></Grid>
 </Grid>
</Window>
'@
$win = [Windows.Markup.XamlReader]::Load([Xml.XmlNodeReader]::new($xaml))
$ui = @{}
foreach ($n in $xaml.SelectNodes("//*[@*[local-name()='Name' and namespace-uri()='http://schemas.microsoft.com/winfx/2006/xaml']]")) {
  $name = $n.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml'); $el = $win.FindName($name); if ($el) { $ui[$name] = $el }
}

# ---------------------------------------------------------------- Sprache
# Feste Texte der Oberflaeche: Deutsch, Englisch
$UiText = @{
  fav = 'Favorit', 'Favorite'; check = 'Prüfen', 'Check'; rmSource = 'Quelle entfernen', 'Remove source'; copyUrl = 'Adresse kopieren', 'Copy address'; keep = 'Behalten', 'Keep'; remove = 'Entfernen', 'Remove'
  addSource = 'Quelle hinzufügen', 'Add source'; manage = 'Quellen verwalten', 'Manage sources'; scan = 'Nach neuen Themes suchen', 'Look for new themes'; active = 'Aktives Theme', 'Active theme'
  search = 'Name, Autor oder Segment suchen, z. B. git', 'Search name, author or segment, e.g. git'; allow = 'Trotzdem Vorschau erzeugen', 'Create preview anyway'
  tryTip = 'Öffnet ein neues Fenster mit diesem Theme', 'Opens a new window with this theme'; try = 'Im Terminal testen', 'Try in terminal'; apply = 'Anwenden', 'Apply'
  all = 'Alle', 'All'; oneLine = 'Einzeilig', 'One line'; multiLine = 'Mehrzeilig', 'Multi-line'; mode = 'Hell/Dunkel', 'Light/Dark'
  manageHelp = '»Prüfen« schaut nach, ob es die Quelle und ihre Themes noch gibt, und ändert nichts. Beim Entfernen bleiben Favoriten und das aktive Theme erhalten.', '»Check« looks whether the source and its themes still exist and changes nothing. Removing a source keeps your favorites and the active theme.'
  checkAll = 'Alle prüfen', 'Check all'; done = 'Fertig', 'Done'; addTitle = 'Themes hinzufügen', 'Add themes'
  addHelp = 'Gib eine Haupt-URL an, dann werden alle Themes dort gefunden: GitHub-Repo, Ordner, Profil oder Diskussionen, Gist-Sammlung oder Webseite. Ein Link auf ein einzelnes Theme geht auch.', 'Enter a main URL and all themes there are found: GitHub repo, folder, profile or discussions, gist collection or website. A link to a single theme works too.'
  rmTheme = 'Theme entfernen', 'Remove theme'; restore = 'Wiederherstellen', 'Restore'
  update = 'Themes aktualisieren', 'Update themes'; updateTip = 'Lädt alle Themes neu und zeichnet die Vorschauen', 'Downloads all themes again and redraws the previews'
  find = 'Suchen', 'Search'; none = 'Keine', 'None'; cancel = 'Abbrechen', 'Cancel'; import = 'Übernehmen', 'Add'
}
function Set-Texts { foreach ($k in $UiText.Keys) { $win.Resources["t_$k"] = $UiText[$k][[int]($script:Lang -eq 'en')] } }
# Gespeichert bleiben die Namen auf Deutsch, uebersetzt wird nur die Anzeige
function Get-SourceTitle($s) {
  if ($script:Lang -ne 'en') { return $s.Title }
  switch ($s.Id) { 'mine' { 'My collection' } 'own' { 'Own themes' } default { $s.Title -replace ' \(offiziell\)$', ' (official)' -replace '^Diskussionen \(', 'Discussions (' } }
}
# Links ist wenig Platz: heisst ein Projekt nur "oh-my-posh-themes", sagt erst der Besitzer, welches es ist
function Get-NavTitle($s) {
  if ($s.Kind -eq 'Themenseite') { return (L 'GitHub-Themenseite' 'GitHub topic page') }
  if ($s.Url -match '^https://github\.com/([^/]+)/(?:((my[-_])?(oh[-_]?my[-_]?)?posh[-_]?)?themes?|dotfiles)(/|$)') {
    $owner = $Matches[1]
    if (@($Sources.Values | Where-Object { $_.Url -like "https://github.com/$owner/*" }).Count -eq 1) { return $owner }
  }
  Get-SourceTitle $s
}
function Copy-Text([string]$Text) { [Windows.Clipboard]::SetText($Text) }
function Copy-SourceUrl([string]$Url) {
  if (-not $Url) { return }
  try { Copy-Text $Url; Show-Toast (L 'Adresse kopiert.' 'Address copied.') }
  catch { Show-Toast (L 'Kopieren ging nicht, die Zwischenablage ist gerade belegt.' 'Could not copy, the clipboard is busy.') }
}
function Get-KindName([string]$Kind) {
  if ($script:Lang -ne 'en') { return $Kind }
  switch ($Kind) { 'Webseite' { 'Website' } 'Diskussionen' { 'Discussions' } 'Einzelnes Theme' { 'Single theme' } 'GitHub-Repo' { 'GitHub repo' } 'Repo-Ordner' { 'Repo folder' } 'Gist-Sammlung' { 'Gist collection' } 'Themenseite' { 'Topic page' } 'GitHub-Profil' { 'GitHub profile' } default { $Kind } }
}
function Update-ThemeText($t) {
  $t.Badge = if ($t.HasCommand) { L 'Befehle' 'Commands' } elseif ($t.IsNew) { L 'Neu' 'New' } else { '' }
  $t.AuthorText = switch ($t.Author) { 'mitgeliefert' { L 'mitgeliefert' 'included' } 'lokal' { L 'lokal' 'local' } default { $t.Author } }
  $t.Status = if ($t.Image) { '' } elseif (-not $t.Done) { L 'Vorschau wird erzeugt …' 'Creating preview …' }
  elseif ($t.HasCommand) { if ($t.Allowed) { $t.Error } else { L 'Enthält Befehle – Vorschau erst nach Klick' 'Runs commands – preview only after a click' } }
  elseif ($t.Error -match '404') { L 'Quelle gibt es nicht mehr' 'Source no longer exists' } else { L 'Keine Vorschau möglich' 'No preview available' }
}
function Set-Language([string]$New) {
  if ($New -eq $script:Lang) { return }
  $script:Lang = $New
  if (-not $Shot -or $env:POSHNEXT_DATA) { [IO.File]::WriteAllText($LangFile, $New) }
  Set-Texts
  foreach ($t in $Themes.Values) { Update-ThemeText $t }
  # Fertige Pruefergebnisse sind in der alten Sprache geschrieben
  foreach ($k in @($Checks.Keys)) { if ($Checks[$k].State -ne 'laeuft') { $Checks.Remove($k) } }
  Update-Nav; Update-Cards; Update-Active; Update-Info; Show-Hero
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
$LoadCode = '$r = Get-ThemeDetails $a -AllowCommands:$b; if ($r.Ok) { try { $r.Pic = ConvertFrom-PromptSvg $r.Svg; try { Save-CardImage $a.Id $r $r.Pic } catch {} } catch { $r.Ok = $false; $r.Error = $_.Exception.Message } }; $r'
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
    if ($script:CmdDirty -and ($script:Rendering -le 0 -or $script:CmdClock.ElapsedMilliseconds -gt 1000)) {
      $script:CmdDirty = $false; $script:CmdClock.Restart(); Update-Nav; if ($script:NavId -eq 'cmd') { Update-Cards }
    }
    Update-Info
  })

# ---------------------------------------------------------------- Bibliothek
$Themes = [Collections.Specialized.OrderedDictionary]::new(); $Sources = [ordered]@{}; $Names = @{}
$Deleted = [Collections.Generic.HashSet[string]]::new(); $script:PurgeAsk = ''   # endgueltig geloeschte Kennungen
$script:Selected = $null; $script:HeartOff = New-Brush '#A2A7B1'; $script:Rendering = 0; $script:NavId = 'all'
$TermDefault = New-Brush '#151515'
$script:CmdDirty = $false; $script:CmdClock = [Diagnostics.Stopwatch]::StartNew()

# Gleiche Namen liessen sich in der Liste nicht unterscheiden: der zweite bekommt den Autor dazu
function Get-FreeName($t) {
  $base = [string]$t.Name; $n = $base; $k = 1
  while ($Names[$n] -and $Names[$n] -ne $t.Id -and $Themes.Contains($Names[$n])) { $k++; $n = if ($k -eq 2) { "$base ($($t.Author))" } else { "$base ($($t.Author) $($k - 1))" } }
  $Names[$n] = $t.Id; $n
}
function Add-Theme($t, [string]$SourceId, [bool]$IsNew) {
  if ($Themes.Contains($t.Id)) { $x = $Themes[$t.Id]; if ($SourceId -notin $x.Src) { $x.Src = @($x.Src) + $SourceId }; return $false }
  $e = [Dynamic.ExpandoObject]::new()
  $vals = @{ Id = $t.Id; Name = (Get-FreeName $t); Url = $t.Url; Author = $t.Author; Src = @($SourceId); Fav = $false; Heart = [string][char]0xEB51; HeartBrush = $HeartOff
    Image = $null; TermBg = $TermDefault; CardW = 0.0; CardH = 0.0; W = 0.0; H = 0.0; Status = ''; Badge = ''; AuthorText = ''; IsNew = $IsNew; Removed = $false; Vector = $null; VectorAsked = $false; Done = $false; Allowed = $false; Error = ''
    Segments = @(); Style = ''; Lines = 0; File = ''; Colors = @(); HasCommand = $false; Loaded = $false }
  foreach ($k in $vals.Keys) { $e.$k = $vals[$k] }
  Update-ThemeText $e; $Themes[$t.Id] = $e; return $true
}
function Set-Look($t, $Width, $Height, $Colors, [string]$Background, $Image) {
  $t.W = $Width; $t.H = $Height; $t.Colors = @($Colors); $t.TermBg = New-Brush $Background
  $s = [Math]::Min(0.78, 84 / $t.H); $t.CardW = $t.W * $s; $t.CardH = $t.H * $s
  $t.Image = $Image
}
# Grosse Vorschau oben: die Vektorfassung erst fuer das gewaehlte Theme erzeugen
function Request-Vector($t) {
  $svg = [IO.Path]::Combine($PreviewDir, "$($t.Id).svg")
  if ($t.VectorAsked -or -not [IO.File]::Exists($svg)) { return }
  $t.VectorAsked = $true
  Start-Job2 'try { @{ Id = $a; Image = (ConvertFrom-PromptSvg $b).Image } } catch {}' @($t.Id, $svg) {
    param($r, $err)
    if (-not $r) { return }
    $t = $Themes[$r.Id]; if (-not $t) { return }
    $t.Vector = $r.Image
    if ($script:Selected -and $script:Selected.Id -eq $t.Id) { $ui.HeroImg.Source = $t.Vector }
  }
}
function Request-Preview($t, [bool]$Allow = $false) {
  if ($t.Loaded -and -not $Allow) { return }
  if (-not $Allow) {
    $c = Get-CachedPreview $t
    if ($c) {
      $x = $c.Meta; $t.Loaded = $true; $t.Done = $true
      $t.Segments = @($x.Segments); $t.Style = $x.Style; $t.Lines = $x.Lines; $t.HasCommand = $x.HasCommand; $t.File = $c.File
      Set-Look $t $x.W $x.H $x.Colors $x.Background $c.Image
      Update-ThemeText $t
      if ($script:Selected -and $script:Selected.Id -eq $t.Id) { Show-Hero }
      return
    }
  }
  $t.Loaded = $true; $script:Rendering++; if ('mine' -in $t.Src) { $Allow = $true }  # eigene Sammlung gilt als vertraut
  $t.Allowed = $Allow
  Start-Job2 $LoadCode @([pscustomobject]@{ Id = $t.Id; Url = $t.Url }, $Allow) {
    param($r, $err)
    $script:Rendering--
    if (-not $r) { return }
    $t = $Themes[$r.Id]; if (-not $t) { return }
    $t.Segments = $r.Segments; $t.Style = $r.Style; $t.Lines = $r.Lines; $t.File = $r.File; $t.HasCommand = $r.HasCommand
    if ($r.Ok) {
      $t.Vector = $r.Pic.Image
      Set-Look $t $r.Pic.Width $r.Pic.Height $r.Pic.Colors $r.Pic.Background $r.Pic.Image
    }
    $t.Done = $true; $t.Error = $r.Error; Update-ThemeText $t
    if (Test-CommandsOpen $t) { $script:CmdDirty = $true }   # Zaehler links nachziehen (im Zeitgeber, gebuendelt)
    if ($script:Selected -and $script:Selected.Id -eq $t.Id) { Show-Hero }
  }
}
function Save-Library {
  if ($Shot -and -not $env:POSHNEXT_DATA) { return }  # Bilder und Tests veraendern die echte Sammlung nicht
  $o = @{ Sources = @($Sources.Values | Select-Object Id, Title, Kind, Url); Deleted = [string[]]@($Deleted); Themes = @($Themes.Values | ForEach-Object { @{ Id = $_.Id; Name = $_.Name; Url = $_.Url; Author = $_.Author; Src = @($_.Src); Fav = $_.Fav; Removed = $_.Removed } }) }
  [IO.File]::WriteAllText("$LibFile.tmp", ($o | ConvertTo-Json -Depth 5)); [IO.File]::Move("$LibFile.tmp", $LibFile, $true)
}
function Set-Fav($t, [bool]$on) {
  $t.Fav = $on; $t.Heart = [string][char]$(if ($on) { 0xEB52 } else { 0xEB51 }); $t.HeartBrush = if ($on) { $HeartOn } else { $HeartOff }
}

# ---------------------------------------------------------------- Anzeige
function Get-KindIcon([string]$Kind) { [string][char]$(switch ($Kind) { 'Sammlung' { 0xE8B7 } 'Webseite' { 0xE774 } default { 0xE71B } }) }
# Erst die eigenen Sammlungen, darunter die Quellen mit Adresse alphabetisch nach dem angezeigten Namen
function Get-SortedSources([scriptblock]$Title) {
  $Sources.Values | Where-Object { -not $_.Url }
  $Sources.Values | Where-Object Url | Sort-Object { & $Title $_ }
}
# Offen: ein Theme mit Befehlen, dessen Vorschau noch nie erlaubt wurde
function Test-CommandsOpen($t) { $t.HasCommand -and -not $t.Allowed -and -not $t.Image }
function Update-Nav {
  $script:NavBusy = $true
  $all = @($Themes.Values | Where-Object { -not $_.Removed }); $gone = $Themes.Count - $all.Count
  if (-not $gone -and $script:NavId -eq 'removed') { $script:NavId = 'all' }
  $open = @($all | Where-Object { Test-CommandsOpen $_ }).Count
  $rows = @(
    [pscustomobject]@{ Id = 'all'; Icon = [string][char]0xE80A; Title = (L 'Alle Themes' 'All themes'); Count = $all.Count; Url = $null }
    [pscustomobject]@{ Id = 'fav'; Icon = [string][char]0xEB51; Title = (L 'Favoriten' 'Favorites'); Count = @($all | Where-Object Fav).Count; Url = $null }
    if ($open -or $script:NavId -eq 'cmd') { [pscustomobject]@{ Id = 'cmd'; Icon = [string][char]0xE756; Title = (L 'Befehle offen' 'Commands pending'); Count = $open; Url = $null } }
    foreach ($s in Get-SortedSources { param($x) Get-NavTitle $x }) { $id = $s.Id; [pscustomobject]@{ Id = $id; Icon = Get-KindIcon $s.Kind; Title = Get-NavTitle $s; Count = @($all | Where-Object { $id -in $_.Src }).Count; Url = $s.Url; Tip = if ($s.Url) { "$(Get-SourceTitle $s)`n$($s.Url)" }; CanCopy = "$($s.Url)" -match '^https?://'; CopyTip = "$(L 'Adresse kopieren' 'Copy address')`n$($s.Url)" } }
    if ($gone) { [pscustomobject]@{ Id = 'removed'; Icon = [string][char]0xE74D; Title = (L 'Entfernt' 'Removed'); Count = $gone; Url = $null } })
  # Ueber den Quellen mit Adresse steht eine Ueberschrift
  $first = $rows | Where-Object Url | Select-Object -First 1
  foreach ($row in $rows) { $row | Add-Member Head $(if ($row -eq $first) { L 'QUELLEN' 'SOURCES' }) ; $row | Add-Member HeadVis $(if ($row -eq $first) { 'Visible' } else { 'Collapsed' }) }
  $ui.Nav.ItemsSource = $rows
  $ui.Nav.SelectedItem = $rows | Where-Object Id -eq $script:NavId | Select-Object -First 1
  $script:NavBusy = $false
}
function Update-Cards {
  $q = $ui.Search.Text.Trim(); $f = [string]($ui.Chips.Children | Where-Object IsChecked | Select-Object -First 1).Tag; $nav = $script:NavId
  $list = @($Themes.Values | Where-Object {
      $(if ($nav -eq 'removed') { $_.Removed } else { -not $_.Removed -and ($nav -eq 'all' -or ($nav -eq 'fav' -and $_.Fav) -or ($nav -eq 'cmd' -and (Test-CommandsOpen $_)) -or $nav -in $_.Src) }) -and
      (-not $q -or $_.Name.Contains($q, 'OrdinalIgnoreCase') -or "$($_.Author)".Contains($q, 'OrdinalIgnoreCase') -or $q -in $_.Segments) -and
      (-not $f -or $_.Style -eq $f -or ($f -eq '1' -and $_.Lines -eq 1) -or ($f -eq '2' -and $_.Lines -gt 1)) } | Sort-Object Name)
  $script:Shown = $list.Count
  if ($nav -eq 'removed') { foreach ($x in $list) { Request-Preview $x } }
  # Ohne PSObject-Huelle, sonst bekommt WPF Aenderungen (Herz, Vorschau) nicht mit
  $plain = [Collections.Generic.List[object]]::new(); foreach ($x in $list) { $plain.Add($x.PSObject.BaseObject) }
  $ui.Cards.ItemsSource = $plain
  $ui.Empty.Visibility = if ($list.Count) { 'Collapsed' } else { 'Visible' }
  # Ist die Ansicht selbst leer, darf oben kein Theme von vorher stehen bleiben (bei Suche und Filter bleibt es)
  $ui.Hero.Visibility = if ($list.Count -or $q -or $f) { 'Visible' } else { 'Collapsed' }
  $ui.EmptyText.Text = if ($nav -eq 'fav' -and -not $q) { L 'Noch keine Favoriten. Ein Klick auf das Herz merkt ein Theme vor.' 'No favorites yet. Click the heart to keep a theme.' } elseif ($nav -eq 'cmd' -and -not $q) { L 'Kein Theme mit Befehlen ist mehr offen.' 'No theme with commands is pending.' } else { L 'Kein Theme passt zu Suche und Filter.' 'No theme matches search and filter.' }
  if ($script:Selected) { $m = $list | Where-Object Id -eq $script:Selected.Id | Select-Object -First 1; if ($m) { $ui.Cards.SelectedItem = $m.PSObject.BaseObject } }
}
function Update-Info {
  $ui.Info.Text = if ($script:Rendering -gt 0) { L "$($script:Shown) Themes, $($script:Rendering) Vorschauen in Arbeit" "$($script:Shown) themes, creating $($script:Rendering) previews" } else { L "$($script:Shown) Themes" "$($script:Shown) themes" }
}
function Show-Hero {
  $t = $script:Selected; if (-not $t) { return }
  Reset-Ask
  $ui.HeroName.Text = $t.Name; $ui.HeroAuthor.Text = if ($t.Author -eq 'mitgeliefert') { $t.AuthorText } else { L "von $($t.AuthorText)" "by $($t.AuthorText)" }
  $ui.HeroImg.Source = if ($t.Vector) { $t.Vector } else { $t.Image }; $ui.Stage.Background = $t.TermBg
  if ($t.Image -and -not $t.Vector) { Request-Vector $t }
  $ui.HeroNote.Visibility = if ($t.Image) { 'Collapsed' } else { 'Visible' }
  $ui.HeroText.Text = if ($t.HasCommand) { L 'Dieses Theme kann Befehle ausführen, Dateien lesen oder Daten verschicken. Erzeuge die Vorschau nur, wenn du der Quelle vertraust.' 'This theme can run commands, read files or send data. Only create the preview if you trust the source.' } else { $t.Status }
  $ui.BtnAllow.Visibility = if ($t.HasCommand -and -not $t.Image) { 'Visible' } else { 'Collapsed' }
  $ui.HeroColors.ItemsSource = @($t.Colors | ForEach-Object { New-Brush $_ })
  $ui.HeroSegs.Text = if ($t.Segments) { (L 'Kann anzeigen: ' 'Can show: ') + ($t.Segments -join ', ') } else { '' }
  $ui.FavIcon.Text = $t.Heart; $ui.FavIcon.Foreground = $t.HeartBrush
  foreach ($b in $ui.BtnFav, $ui.BtnRemove, $ui.BtnTry, $ui.BtnApply) { $b.Visibility = if ($t.Removed) { 'Collapsed' } else { 'Visible' } }
  $ui.BtnRestore.Visibility = if ($t.Removed) { 'Visible' } else { 'Collapsed' }
  # Mitgelieferte Themes kaemen beim naechsten Start wieder, deshalb nur entfernen
  $ui.BtnPurge.Visibility = if ($t.Removed -and 'own' -notin $t.Src) { 'Visible' } else { 'Collapsed' }
  $script:PurgeAsk = ''; $ui.PurgeText.Text = L 'Endgültig löschen' 'Delete permanently'
}
function Show-Toast([string]$m, [int]$Seconds = 4) {
  $ui.ToastText.Text = $m; $ui.Toast.Visibility = 'Visible'
  if (-not $script:toastTimer) { $script:toastTimer = [Windows.Threading.DispatcherTimer]::new(); $script:toastTimer.Interval = '0:0:4'; $script:toastTimer.Add_Tick({ $ui.Toast.Visibility = 'Collapsed'; $script:toastTimer.Stop() }) }
  $script:toastTimer.Stop(); $script:toastTimer.Interval = [TimeSpan]::FromSeconds($Seconds); $script:toastTimer.Start()
}
function Update-Active {
  # Ohne eigene Auswahl gilt das Theme des echten Profils (nur lesen)
  $last = [IO.Path]::Combine($HOME, '.posh_last_theme.txt'); $script:ActiveUrl = ''
  if ([IO.File]::Exists($ActiveFile)) { $a = [IO.File]::ReadAllText($ActiveFile) | ConvertFrom-Json; $script:ActiveUrl = $a.Url; $ui.ActiveName.Text = $a.Name }
  elseif ([IO.File]::Exists($last)) { $script:ActiveUrl = [IO.File]::ReadAllText($last).Trim(); $ui.ActiveName.Text = [IO.Path]::GetFileName($script:ActiveUrl) -replace $ThemePattern, '' }
  else { $ui.ActiveName.Text = L 'noch keins gewählt' 'none selected yet' }
}

# ---------------------------------------------------------------- Aktionen
# Themes mit Befehlen laufen erst nach einer zweiten Bestaetigung. $CanConfirm = $false fragt nur (Doppelklick).
function Reset-Ask {
  $script:Ask = ''; $ui.CmdWarn.Visibility = 'Collapsed'
  $ui.ApplyText.SetResourceReference([Windows.Controls.TextBlock]::TextProperty, 't_apply')
  $ui.TryText.SetResourceReference([Windows.Controls.TextBlock]::TextProperty, 't_try')
  $ui.BtnAllow.SetResourceReference([Windows.Controls.ContentControl]::ContentProperty, 't_allow')
}
function Confirm-Commands($t, [string]$Action, [bool]$CanConfirm = $true) {
  $txt = [IO.File]::ReadAllText($t.File)
  if (-not $t.HasCommand -and -not (Test-ThemeCommands $txt)) { return $true }
  if ($CanConfirm -and $script:Ask -eq "$Action|$($t.Id)") {
    # Ein hastiger Doppelklick auf den Knopf zaehlt nicht als Bestaetigung
    if ($script:AskClock.ElapsedMilliseconds -lt 700) { return $false }
    Reset-Ask; return $true
  }
  Reset-Ask; $script:Ask = "$Action|$($t.Id)"; $script:AskClock = [Diagnostics.Stopwatch]::StartNew()
  if ($Action -eq 'apply') { $ui.ApplyText.Text = L 'Wirklich anwenden?' 'Really apply?' } elseif ($Action -eq 'preview') { $ui.BtnAllow.Content = L 'Wirklich ausführen?' 'Really run it?' } else { $ui.TryText.Text = L 'Wirklich testen?' 'Really try?' }
  $cmd = Get-ThemeCommandText $txt
  $ui.CmdWarn.Text = (L 'Dieses Theme führt eigene Befehle auf deinem PC aus:' 'This theme runs its own commands on your PC:') + "`n$cmd"
  $ui.CmdWarn.Visibility = 'Visible'; $ui.CmdScroll.ScrollToTop()
  return $false
}
function Set-ActiveTheme {
  $t = $script:Selected; if (-not $t -or -not $t.File) { return }
  if (-not (Confirm-Commands $t 'apply')) { return }
  [IO.File]::WriteAllText("$ActiveFile.tmp", (@{ Name = $t.Name; Url = $t.Url; File = $t.File } | ConvertTo-Json)); [IO.File]::Move("$ActiveFile.tmp", $ActiveFile, $true)
  Update-Active; Show-Toast (L "»$($t.Name)« ist aktiv. Offene Prototyp-Konsolen wechseln beim nächsten Prompt." "»$($t.Name)« is active. Open prototype consoles switch at the next prompt.")
}
# Entfernen heisst ausblenden: die Themes bleiben unter "Entfernt" und kommen auch beim Suchen nicht von selbst zurueck
function Hide-Theme([string[]]$Ids) {   # Kennungen: PowerShell wuerde ein Theme-Objekt beim Uebergeben in seine Felder zerlegen
  $go = [Collections.Generic.List[object]]::new(); $active = $false
  foreach ($i in $Ids) { if ($i -and $Themes.Contains($i)) { $x = $Themes[$i]; if ($x.Url -eq $script:ActiveUrl) { $active = $true } elseif (-not $x.Removed) { $go.Add($x) } } }
  if (-not $go.Count) {
    if ($active) { Show-Toast (L 'Das aktive Theme bleibt. Wende zuerst ein anderes an.' 'The active theme stays. Apply another one first.') }
    return 0
  }
  $at = $ui.Cards.SelectedIndex
  foreach ($t in $go) { $t.Removed = $true }
  Save-Library; Update-Nav; Update-Cards
  if ($ui.Cards.SelectedIndex -lt 0 -and $ui.Cards.Items.Count) { $ui.Cards.SelectedIndex = [Math]::Max(0, [Math]::Min($at, $ui.Cards.Items.Count - 1)) } else { Show-Hero }
  Show-Toast $(if ($go.Count -eq 1) { L "»$($go[0].Name)« ist entfernt. Unter »Entfernt« holst du es zurück." "»$($go[0].Name)« has been removed. You can restore it under »Removed«." } else { L "$($go.Count) Themes sind entfernt. Unter »Entfernt« holst du sie zurück." "$($go.Count) themes have been removed. You can restore them under »Removed«." })
  return $go.Count
}
function Restore-Theme($t) {
  if (-not $t -or -not $t.Removed) { return }
  $t.Removed = $false; Save-Library; Update-Nav; Update-Cards
  if ($ui.Cards.SelectedIndex -lt 0 -and $ui.Cards.Items.Count) { $ui.Cards.SelectedIndex = 0 } else { Show-Hero }
  Show-Toast (L "»$($t.Name)« ist wieder da." "»$($t.Name)« is back.")
}
function Clear-Theme([string]$Id) {
  $t = $Themes[$Id]; if (-not $t -or -not $t.Removed -or 'own' -in $t.Src) { return }
  $at = $ui.Cards.SelectedIndex; $name = $t.Name
  [void]$Deleted.Add($Id); $Themes.Remove($Id); $script:Selected = $null
  # Nur die eigenen Zwischenspeicher im Datenordner
  foreach ($f in [IO.Directory]::GetFiles($ThemeDir, "$Id.omp.*")) { [IO.File]::Delete($f) }
  foreach ($f in [IO.Directory]::GetFiles($PreviewDir, "$Id.*")) { [IO.File]::Delete($f) }
  Save-Library; Update-Nav; Update-Cards
  if ($ui.Cards.Items.Count) { $ui.Cards.SelectedIndex = [Math]::Max(0, [Math]::Min($at, $ui.Cards.Items.Count - 1)) }
  Show-Toast (L "»$name« ist endgültig gelöscht." "»$name« has been deleted permanently.")
}
# Alle Themes neu laden und die Vorschauen neu zeichnen. Entfernte bleiben, wie sie sind.
function Update-AllThemes {
  $todo = @($Themes.Values | Where-Object { -not $_.Removed }); if (-not $todo.Count) { return }
  $script:Upd = @{ Left = $todo.Count; All = $todo.Count; Changed = 0; Gone = 0; Blocked = [Collections.Generic.List[string]]::new() }
  $ui.BtnUpdate.IsEnabled = $false; $ui.BtnScan.IsEnabled = $false
  $ui.UpdateText.Text = L "Lädt 0 von $($todo.Count) …" "Loading 0 of $($todo.Count) …"
  foreach ($t in $todo) {
    Start-Job2 'try { Update-ThemeFile $a } catch { @{ Id = $a.Id; State = "fehlt"; Redraw = $false } }' @([pscustomobject]@{ Id = $t.Id; Url = $t.Url }, $null) { param($r, $err) Complete-ThemeUpdate $r }
  }
}
function Complete-ThemeUpdate($r) {
  $u = $script:Upd; $u.Left--
  # Direkt zuweisen: ueber "if" zurueckgegeben wuerde PowerShell das Theme in seine Felder zerlegen
  $t = $null; if ($r -and $Themes.Contains($r.Id)) { $t = $Themes[$r.Id] }
  if ($t) {
    if ($r.State -in 'geaendert', 'neu') { $u.Changed++ } elseif ($r.State -eq 'fehlt') { $u.Gone++ } elseif ($r.State -eq 'befehle') { $u.Blocked.Add($t.Name) }
    # Das alte Bild bleibt stehen, bis das neue da ist
    if ($r.Redraw -and -not $t.Removed) { $t.Loaded = $false; $t.Done = $false; $t.Vector = $null; $t.VectorAsked = $false; Request-Preview $t }
  }
  if ($u.Left -gt 0) { $ui.UpdateText.Text = L "Lädt $($u.All - $u.Left) von $($u.All) …" "Loading $($u.All - $u.Left) of $($u.All) …"; return }
  $ui.UpdateText.SetResourceReference([Windows.Controls.TextBlock]::TextProperty, 't_update')
  $ui.BtnUpdate.IsEnabled = $true; $ui.BtnScan.IsEnabled = $true
  $c = $u.Changed; $g = $u.Gone; $b = $u.Blocked.Count
  $msg = $(if ($c -eq 0) { L "$($u.All) Themes geprüft, keines hat sich geändert." "$($u.All) themes checked, none has changed." } elseif ($c -eq 1) { L "$($u.All) Themes geprüft, 1 hat sich geändert." "$($u.All) themes checked, 1 has changed." } else { L "$($u.All) Themes geprüft, $c haben sich geändert." "$($u.All) themes checked, $c have changed." })
  if ($g) { $msg += L " $g nicht erreichbar, dort bleibt der bisherige Stand." " $g not reachable, they stay as they were." }
  if ($b) { $names = ($u.Blocked | Select-Object -First 3) -join ', '; if ($b -gt 3) { $names += ' …' }; $msg += L " Nicht übernommen, weil die neue Fassung eigene Befehle enthält: $names." " Not taken over because the new version runs its own commands: $names." }
  Show-Toast $msg 9
}
function Test-ThemeInTerminal([bool]$CanConfirm = $true) {
  $t = $script:Selected; if (-not $t -or -not $t.File) { return }
  if (-not (Confirm-Commands $t 'try' $CanConfirm)) { return }
  if ([IO.File]::ReadAllText($t.File).Contains('POSH_FCB')) { $env:POSH_FCB = 'Sa 18:30  Bayern – Dortmund'; $env:POSH_FCB_MODE = 'next' }   # nur Beispieltext
  $cmd = "oh-my-posh init pwsh --config '$($t.File.Replace("'", "''"))' | Invoke-Expression"
  Start-Process pwsh -ArgumentList '-NoLogo', '-NoProfile', '-NoExit', '-EncodedCommand', ([Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))) -WorkingDirectory $DemoDir
}
function Find-Source {
  $u = $ui.SrcUrl.Text.Trim(); if (-not $u) { return }
  $ui.SrcInfo.Text = L 'Suche läuft …' 'Searching …'; $ui.FoundList.ItemsSource = $null; $ui.BtnFind.IsEnabled = $false; $ui.BtnImport.IsEnabled = $false
  Start-Job2 'Find-Themes $a' @($u, $null) {
    param($r, $err)
    $ui.BtnFind.IsEnabled = $true
    if ($err -or -not $r) { $ui.SrcInfo.Text = Get-WebErrorText $err; return }
    $script:Found = $r
    # Bei GitHub-Quellen ist der Inhalt schon vor dem Laden vergleichbar
    $have = @{}
    if (@($r.Items | Where-Object Sha).Count) { foreach ($x in $Themes.Values) { $f = @([IO.Directory]::GetFiles($ThemeDir, "$($x.Id).omp.*"))[0]; if ($f) { $have[(Get-BlobSha $f)] = $x.Name } } }
    $rows = [Collections.Generic.List[object]]::new(); foreach ($i in $r.Items) { $e = [Dynamic.ExpandoObject]::new(); $known = $Themes.Contains($i.Id); $out = $known -and $Themes[$i.Id].Removed; $del = $Deleted.Contains($i.Id); $e.Name = $i.Name; $topic = $r.Kind -eq 'Themenseite'; $e.Use = -not ($out -or $del -or $topic); $e.Note = if ($del) { L 'gelöscht' 'deleted' } elseif ($out) { L 'entfernt' 'removed' } elseif ($known) { L 'schon vorhanden' 'already added' } elseif ($topic) { $i.Author } else { '' }; $e.Theme = $i; $e.Known = $known -or $del; if (-not $e.Known -and $i.Sha -and $have[$i.Sha]) { $e.Use = $false; $e.Known = $true; $e.Note = L "gleich wie »$($have[$i.Sha])«" "same as »$($have[$i.Sha])«" }; $rows.Add($e.PSObject.BaseObject) }
    $new = @($rows | Where-Object { -not $_.Known }).Count
    $ui.FoundList.ItemsSource = $rows
    $ui.SrcInfo.Text = if ($rows.Count) { L "$($r.Kind) »$($r.Title)«: $($rows.Count) Themes gefunden, davon $new neu." "$(Get-KindName $r.Kind) »$(Get-SourceTitle $r)«: $($rows.Count) themes found, $new of them new." } else { L 'Hier wurden keine Themes gefunden (gesucht wird nach .omp.json, .omp.yaml und .omp.toml).' 'No themes found here (looking for .omp.json, .omp.yaml and .omp.toml).' }
    # Auf Themenseiten liegt Fremdes aus vielen Projekten: nichts ist vorausgewaehlt
    if ($r.Kind -eq 'Themenseite' -and $rows.Count) { $ui.SrcInfo.Text += L " Hake an, was du möchtest." " Tick the ones you want." }
    if ($r.Skipped) { $ui.SrcInfo.Text += L " $($r.Skipped) Projekte ließen sich nicht lesen." " $($r.Skipped) projects could not be read." }
    $ui.BtnImport.IsEnabled = $rows.Count -gt 0
  }
}
function Import-Found {
  $r = $script:Found; $use = @($ui.FoundList.ItemsSource | Where-Object Use); if (-not $use.Count) { return }
  if (-not $Sources.Contains($r.Id)) { $Sources[$r.Id] = [pscustomobject]@{ Id = $r.Id; Title = $r.Title; Kind = $r.Kind; Url = $r.Url } }
  $n = 0; $renamed = 0; foreach ($e in $use) { [void]$Deleted.Remove($e.Theme.Id); if (Add-Theme $e.Theme $r.Id $true) { $n++; if ($Themes[$e.Theme.Id].Name -cne $e.Theme.Name) { $renamed++ } } elseif ($Themes[$e.Theme.Id].Removed) { $Themes[$e.Theme.Id].Removed = $false; $n++ }; Request-Preview $Themes[$e.Theme.Id] }
  $script:NavId = $r.Id; $ui.Overlay.Visibility = 'Collapsed'; Save-Library; Update-Nav; Update-Cards; $msg = L "$n neue Themes übernommen." "$n new themes added."
  if ($renamed) { $msg += L " $renamed mit schon vergebenem Namen: der Autor steht in Klammern dahinter." " $renamed had a name already in use: the author is added in brackets." }
  Show-Toast $msg 6
}
function Search-AllSources {
  $todo = @($Sources.Values | Where-Object { $_.Url -and $_.Kind -ne 'Themenseite' }); $script:ScanLeft = $todo.Count; $script:ScanNew = 0; $script:ScanFail = 0
  if (-not $todo.Count) { return }
  $ui.BtnScan.IsEnabled = $false
  foreach ($s in $todo) {
    Start-Job2 '$e = ""; try { $r = Find-Themes $a } catch { $r = $null; $e = "$_" }; @{ Src = $b; R = $r; E = $e }' @($s.Url, $s.Id) {
      param($x, $err)
      $script:ScanLeft--
      if ($x -and -not $Sources.Contains($x.Src)) { }  # inzwischen entfernt
      elseif ($x -and $x.R) { foreach ($i in $x.R.Items) { if ($Deleted.Contains($i.Id)) { continue }; if (Add-Theme $i $x.Src (-not $script:FirstRun)) { $script:ScanNew++ }; Request-Preview $Themes[$i.Id] } } else { $script:ScanFail++; $script:LastError = "$err $($x.E)" }
      if ($script:ScanLeft -eq 0) {
        $ui.BtnScan.IsEnabled = $true; $script:FirstRun = $false; Save-Library; Update-Nav; Update-Cards
        $m = if ($script:ScanNew) { L "$($script:ScanNew) neue Themes gefunden." "$($script:ScanNew) new themes found." } else { L 'Keine neuen Themes.' 'No new themes.' }
        if ($script:ScanFail) { $m += L " $($script:ScanFail) Quellen waren nicht erreichbar." " $($script:ScanFail) sources were not reachable." }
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
  $keep = @($only | Where-Object { -not $_.Removed -and ($_.Fav -or $_.Url -eq $script:ActiveUrl) }); $kid = @($keep.Id)
  @{ Go = @($only | Where-Object { $_.Id -notin $kid }); Keep = $keep }
}
# Themes, die es laut letzter Pruefung nicht mehr gibt und die noch in der Uebersicht stehen
function Get-DeadThemes([string]$Id) {
  foreach ($i in $Checks[$Id].GoneIds) { if ($i -and $Themes.Contains($i) -and -not $Themes[$i].Removed -and $Themes[$i].Url -ne $script:ActiveUrl) { $i } }
}
function Update-SourceRow([string]$Id) {
  $e = $SrcRows[$Id]; $s = $Sources[$Id]; if (-not $e -or -not $s) { return }
  $n = @($Themes.Values | Where-Object { $Id -in $_.Src -and -not $_.Removed }).Count; $c = $Checks[$Id]; $ask = $script:AskId -eq $Id
  $dead = @(Get-DeadThemes $Id).Count; $e.GoneVis = if ($dead -and -not $ask) { 'Visible' } else { 'Collapsed' }
  $e.GoneText = if ($dead -eq 1) { L 'Fehlendes Theme entfernen' 'Remove missing theme' } else { L "$dead fehlende Themes entfernen" "Remove $dead missing themes" }
  $e.CountText = if ($n -eq 1) { '1 Theme' } else { "$n Themes" }; if ($script:Lang -eq 'en') { $e.CountText = $e.CountText.ToLower() }
  $e.Idle = -not ($c -and $c.State -eq 'laeuft')
  $e.Status = if ($c) { $c.Text } else { '' }; $e.StatusBrush = Get-StateBrush $c.State
  $e.StatusIcon = [string][char]$(switch ($c.State) { 'ok' { 0xE73E } 'warnung' { 0xE7BA } 'fehler' { 0xEA39 } default { 0xE72C } })
  $e.Tip = if ($c.Gone) { (L "Nicht mehr da:`n" "No longer there:`n") + ($c.Gone -join "`n") } else { $null }
  $e.StatusVis = if ($c -and -not $ask) { 'Visible' } else { 'Collapsed' }; $e.AskVis = if ($ask) { 'Visible' } else { 'Collapsed' }; $e.BtnVis = if ($ask) { 'Collapsed' } else { 'Visible' }
  if ($ask) {
    $p = Get-RemovePlan $Id; $g = @($p.Go | Where-Object { -not $_.Removed }).Count; $k = $p.Keep.Count
    $e.AskText = $(if ($g -eq 1) { L '1 Theme verschwindet aus der Übersicht.' '1 theme disappears from the list.' } elseif ($g) { L "$g Themes verschwinden aus der Übersicht." "$g themes disappear from the list." } else { L 'Es verschwindet kein Theme.' 'No theme disappears.' }) + $(if ($k -eq 1) { L ' 1 Favorit oder aktives Theme bleibt.' ' 1 favorite or active theme stays.' } elseif ($k) { L " $k Favoriten oder aktive Themes bleiben." " $k favorites or active themes stay." } else { '' })
  }
}
function Show-Manage {
  $script:AskId = ''; $SrcRows.Clear(); $list = [Collections.Generic.List[object]]::new()
  foreach ($s in Get-SortedSources { param($x) Get-SourceTitle $x }) {
    $e = [Dynamic.ExpandoObject]::new(); $e.Id = $s.Id; $e.Title = Get-SourceTitle $s; $e.Icon = Get-KindIcon $s.Kind
    $e.Url = if ($s.Url) { $s.Url } elseif ($s.Id -eq 'own') { L 'Mit dem Theme-Manager mitgeliefert, bleibt immer erhalten' 'Comes with the theme manager, always kept' } else { L 'Aus deinem bisherigen Profil übernommen, bleibt immer erhalten' 'Taken from your previous profile, always kept' }
    $e.RmVis = if ($s.Id -in 'mine', 'own') { 'Hidden' } else { 'Visible' }; $e.AskText = ''
    $e.CopyVis = if ("$($s.Url)" -match '^https?://') { 'Visible' } else { 'Collapsed' }
    $SrcRows[$s.Id] = $e; Update-SourceRow $s.Id; $list.Add($e.PSObject.BaseObject)
  }
  $ui.SrcList.ItemsSource = $list; $ui.Manage.Visibility = 'Visible'; [void]$ui.BtnManageClose.Focus()
}
function Start-SourceCheck([string]$Id) {
  $s = $Sources[$Id]; if (-not $s -or $Checks[$Id].State -eq 'laeuft') { return }
  $known = @($Themes.Values | Where-Object { $Id -in $_.Src -and -not $_.Removed } | ForEach-Object { [pscustomobject]@{ Id = $_.Id; Name = $_.Name; Url = $_.Url } })
  $Checks[$Id] = @{ State = 'laeuft'; Text = (L 'Wird geprüft …' 'Checking …') }; Update-SourceRow $Id; $ui.BtnCheckAll.IsEnabled = $false
  $a = [pscustomobject]@{ Id = $Id; Kind = $s.Kind; Url = $s.Url; Known = $known; All = [string[]](@($Themes.Keys) + @($Deleted)) }
  Start-Job2 'try { Test-Source $a $a.Known $a.All } catch { @{ Id = $a.Id; State = "fehler"; Text = (L "Prüfung fehlgeschlagen: $_" "Check failed: $_") } }' @($a, $null) {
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
  Show-Manage; Show-Toast (L "»$($s.Title)« ist entfernt." "»$(Get-SourceTitle $s)« has been removed.")
}

# ---------------------------------------------------------------- Ereignisse
$ui.BtnManage.Add_Click({ Show-Manage }); $ui.BtnManageClose.Add_Click({ $ui.Manage.Visibility = 'Collapsed' })
$ui.BtnCheckAll.Add_Click({ foreach ($id in @($Sources.Keys)) { Start-SourceCheck $id } })
$ui.SrcList.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler] { param($s, $e)
    $id = $e.OriginalSource.DataContext.Id; if (-not $id) { return }
    switch ($e.OriginalSource.Tag) {
      'copy' { Copy-SourceUrl $Sources[$id].Url }
      'check' { Start-SourceCheck $id }
      'rm' { $old = $script:AskId; $script:AskId = $id; if ($old) { Update-SourceRow $old }; Update-SourceRow $id }
      'no' { $script:AskId = ''; Update-SourceRow $id }
      'yes' { Remove-Source $id }
      'gone' { $k = Hide-Theme @(Get-DeadThemes $id); if ($k) { $Checks[$id] = @{ State = 'ok'; Text = $(if ($k -eq 1) { L '1 fehlendes Theme entfernt.' '1 missing theme removed.' } else { L "$k fehlende Themes entfernt." "$k missing themes removed." }) }; foreach ($x in @($SrcRows.Keys)) { Update-SourceRow $x } } }
    } })
$ui.Nav.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler] { param($s, $e) if ($e.OriginalSource.Tag -eq 'copy') { Copy-SourceUrl $e.OriginalSource.DataContext.Url } })
$ui.Nav.Add_SelectionChanged({ if (-not $script:NavBusy -and $ui.Nav.SelectedItem) { $script:NavId = $ui.Nav.SelectedItem.Id; Update-Cards
      # Oben darf in "Entfernt" kein anderes Theme stehen bleiben, und ausserhalb kein entferntes
      if ($ui.Cards.SelectedIndex -lt 0 -and $ui.Cards.Items.Count -and ($script:NavId -in 'removed', 'cmd' -or $script:Selected.Removed)) { $ui.Cards.SelectedIndex = 0 } } })
$ui.Cards.Add_SelectionChanged({ if ($ui.Cards.SelectedItem) { $script:Selected = $Themes[$ui.Cards.SelectedItem.Id]; Show-Hero } })
$ui.Cards.Add_MouseDoubleClick({ param($s, $e) if ($e.OriginalSource.DataContext -and $e.OriginalSource.Tag -ne 'fav') { Test-ThemeInTerminal $false } })
$toggleFav = { param($t) Set-Fav $t (-not $t.Fav); Save-Library; Update-Nav; if ($script:Selected -and $script:Selected.Id -eq $t.Id) { Show-Hero } }
$ui.Cards.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler] { param($s, $e) if ($e.OriginalSource.Tag -eq 'fav') { & $toggleFav $Themes[$e.OriginalSource.DataContext.Id] } })
$ui.Cards.Add_SizeChanged({ $c = [Math]::Max(2, [Math]::Floor($ui.Cards.ActualWidth / 340)); $f = { param($v) for ($i = 0; $i -lt [Windows.Media.VisualTreeHelper]::GetChildrenCount($v); $i++) { $k = [Windows.Media.VisualTreeHelper]::GetChild($v, $i); if ($k -is [Windows.Controls.Primitives.UniformGrid]) { return $k }; $r = & $f $k; if ($r) { return $r } } }; $g = & $f $ui.Cards; if ($g) { $g.Columns = $c } })
$ui.Search.Add_TextChanged({ $ui.SearchHint.Visibility = if ($ui.Search.Text) { 'Collapsed' } else { 'Visible' }; Update-Cards })
foreach ($c in $ui.Chips.Children) { $c.Add_Checked({ Update-Cards }) }
$ui.BtnFav.Add_Click({ if ($script:Selected) { & $toggleFav $script:Selected } })
$ui.BtnRemove.Add_Click({ [void](Hide-Theme $script:Selected.Id) }); $ui.BtnRestore.Add_Click({ Restore-Theme $script:Selected })
$ui.BtnPurge.Add_Click({
    $t = $script:Selected; if (-not $t) { return }
    if ($script:PurgeAsk -ne $t.Id) { $script:PurgeAsk = $t.Id; $ui.PurgeText.Text = L 'Wirklich löschen?' 'Really delete?'; return }
    Clear-Theme $t.Id
  })
$ui.BtnApply.Add_Click({ Set-ActiveTheme }); $ui.BtnTry.Add_Click({ Test-ThemeInTerminal })
$ui.BtnAllow.Add_Click({ if ($script:Selected -and (Confirm-Commands $script:Selected 'preview')) { Request-Preview $script:Selected $true; Update-Nav; $ui.HeroText.Text = L 'Vorschau wird erzeugt …' 'Creating preview …' } })
$openAdd = { $ui.Overlay.Visibility = 'Visible'; $ui.SrcInfo.Text = (L 'Beispiel' 'Example') + ': https://github.com/JanDeDobbeleer/oh-my-posh'; $ui.FoundList.ItemsSource = $null; $ui.BtnImport.IsEnabled = $false; [void]$ui.SrcUrl.Focus(); $ui.SrcUrl.SelectAll() }
$ui.BtnUpdate.Add_Click({ Update-AllThemes })
$ui.BtnAdd.Add_Click($openAdd); $ui.BtnScan.Add_Click({ Search-AllSources })
$ui.BtnFind.Add_Click({ Find-Source }); $ui.SrcUrl.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { Find-Source } })
$ui.BtnImport.Add_Click({ Import-Found }); $ui.BtnCancel.Add_Click({ $ui.Overlay.Visibility = 'Collapsed' })
$ui.BtnAll.Add_Click({ foreach ($e in $ui.FoundList.ItemsSource) { $e.Use = $true } }); $ui.BtnNone.Add_Click({ foreach ($e in $ui.FoundList.ItemsSource) { $e.Use = $false } })
$ui.BtnMode.Add_Click({ Set-Mode $(if ($script:Mode -eq 'Light') { 'Dark' } else { 'Light' }) })
$ui.LangDe.Add_Checked({ Set-Language 'de' }); $ui.LangEn.Add_Checked({ Set-Language 'en' })
$ui.CapMin.Add_Click({ $win.WindowState = 'Minimized' }); $ui.CapClose.Add_Click({ $win.Close() })
$ui.CapMax.Add_Click({ $win.WindowState = if ($win.WindowState -eq 'Maximized') { 'Normal' } else { 'Maximized' } })
$win.Add_StateChanged({ $ui.Root.Margin = if ($win.WindowState -eq 'Maximized') { '7' } else { '0' } })
$win.Add_PreviewKeyDown({ param($s, $e)
    if ($e.Key -eq 'Escape') { $ui.Overlay.Visibility = 'Collapsed'; $ui.Manage.Visibility = 'Collapsed' }
    elseif ($e.Key -eq 'Delete' -and $ui.Cards.IsKeyboardFocusWithin -and $script:Selected) { [void](Hide-Theme $script:Selected.Id); [void]$ui.Cards.Focus(); $e.Handled = $true }
    elseif ($e.Key -eq 'F' -and [Windows.Input.Keyboard]::Modifiers -eq 'Control') { [void]$ui.Search.Focus(); $e.Handled = $true }
  })
$win.Add_Closed({ $timer.Stop(); foreach ($j in @($jobs)) { try { [void]$j.PS.BeginStop($null, $null) } catch {} } })

# ---------------------------------------------------------------- Laden
$script:FirstRun = $false
if ([IO.File]::Exists($LibFile)) {
  $l = [IO.File]::ReadAllText($LibFile) | ConvertFrom-Json
  foreach ($s in $l.Sources) { $Sources[$s.Id] = $s }
  foreach ($i in $l.Deleted) { if ($i) { [void]$Deleted.Add($i) } }
  foreach ($t in $l.Themes) { [void](Add-Theme $t $t.Src[0] $false); $Themes[$t.Id].Src = @($t.Src); if ($t.Fav) { Set-Fav $Themes[$t.Id] $true }; if ($t.Removed) { $Themes[$t.Id].Removed = $true } }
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
Set-Texts; $(if ($Lang -eq 'en') { $ui.LangEn } else { $ui.LangDe }).IsChecked = $true
Set-Mode $Mode; Update-Active
# Themes ohne Quelle (nach dem Entfernen behalten) fallen weg, sobald sie weder Favorit noch aktiv sind
foreach ($t in @($Themes.Values)) { if (-not @($t.Src | Where-Object { $_ }).Count -and -not $t.Fav -and $t.Url -ne $script:ActiveUrl) { $Themes.Remove($t.Id) } }
Update-Nav; Update-Cards
$first = $Themes.Values | Where-Object Url -eq $script:ActiveUrl | Select-Object -First 1
if ($first) { $script:Selected = $first; $ui.Cards.SelectedItem = $first.PSObject.BaseObject; Show-Hero } else { $ui.Cards.SelectedIndex = 0 }
# Die Karten nach und nach einhaengen: das Fenster steht dann sofort, statt auf alle zu warten
$script:Rest = [Collections.Generic.Queue[object]]::new(); $script:Fill = [Collections.ObjectModel.ObservableCollection[object]]::new()
$shownNow = @($ui.Cards.ItemsSource)
foreach ($x in $shownNow) { if ($Fill.Count -lt 24) { Request-Preview $x; $Fill.Add($x.PSObject.BaseObject) } else { $Rest.Enqueue($x) } }
$ui.Cards.ItemsSource = $Fill
if ($script:Selected) { Request-Preview $script:Selected; if ($Fill.Contains($script:Selected.PSObject.BaseObject)) { $ui.Cards.SelectedItem = $script:Selected.PSObject.BaseObject } }
$fillTimer = [Windows.Threading.DispatcherTimer]::new([Windows.Threading.DispatcherPriority]::Background); $fillTimer.Interval = [TimeSpan]::FromMilliseconds(15)
$fillTimer.Add_Tick({
    # Wurde die Liste inzwischen neu aufgebaut (Suche, Filter), bleiben nur die Vorschauen nachzuladen
    if (-not [object]::ReferenceEquals($ui.Cards.ItemsSource, $script:Fill)) { $fillTimer.Stop(); while ($script:Rest.Count) { Request-Preview $script:Rest.Dequeue() }; return }
    for ($k = 0; $k -lt 12 -and $script:Rest.Count; $k++) {
      $x = $script:Rest.Dequeue(); Request-Preview $x; $script:Fill.Add($x.PSObject.BaseObject)
      if ($script:Selected -and $script:Selected.Id -eq $x.Id) { $ui.Cards.SelectedItem = $x.PSObject.BaseObject }
    }
    if (-not $script:Rest.Count) { $fillTimer.Stop() }
  })
$win.Add_ContentRendered({
    $timer.Start(); $fillTimer.Start()
    if ($script:FirstRun) { Search-AllSources }
    if ($Shot) { . ([IO.Path]::Combine($PSScriptRoot, $ShotScript)) }
  })
# mythemes startet mit versteckter Konsole; Windows wendet das "versteckt" auf das erste
# Fenster des Prozesses an. Ein leeres Hilfsfenster faengt das ab.
$dummy = [Windows.Window]@{ Width = 1; Height = 1; Left = -9999; Top = -9999; WindowStartupLocation = 'Manual'; WindowStyle = 'None'; ShowInTaskbar = $false; ShowActivated = $false }
$dummy.Show(); $dummy.Close()
[void]$win.ShowDialog()
# Nicht warten: Close() kam manchmal nie zurueck, dann blieb der unsichtbare Prozess stehen
[void]$pool.BeginClose($null, $null)
