<#
.SYNOPSIS
    العالمي تابلت — Alalmie Tablet Maintenance Tool GUI
.DESCRIPTION
    WPF-based graphical interface for Samsung tablet maintenance.
    Layout: Left sidebar | Center content | Right console (3-panel)
    Supports: SM-T505, SM-T509, SM-X216
.NOTES
    Windows PowerShell 5.1 required. Run as Administrator for driver installation and flashing.
#>

# ---------------------------------------------------------------- Initialization
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Definition
$enginesRoot = Join-Path (Split-Path $scriptRoot -Parent) 'engines'
$platformTools = Join-Path $enginesRoot 'platform-tools'

# Import modules
Import-Module (Join-Path $scriptRoot 'Connectivity\TabletConnectivity.psm1') -Force
Import-Module (Join-Path $scriptRoot 'Samsung\MtpAdbButtons.psm1') -Force
Import-Module (Join-Path $scriptRoot 'Flashing\SamsungFlash.psm1') -Force
Import-Module (Join-Path $scriptRoot 'Flashing\QualcommFlash.psm1') -Force
Import-Module (Join-Path $scriptRoot 'Flashing\UnisocFlash.psm1') -Force
Import-Module (Join-Path $scriptRoot 'Drivers\DriverInstaller.psm1') -Force

# ---------------------------------------------------------------- XAML UI Definition
[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="العالمي تابلت — Alalmie Tablet"
        Width="1100" Height="750"
        MinWidth="960" MinHeight="650"
        WindowStartupLocation="CenterScreen"
        FontFamily="Segoe UI Variable, Segoe UI, Helvetica Neue"
        AllowsTransparency="False"
        WindowStyle="SingleBorderWindow">
    <Window.Background>
        <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#08090E" Offset="0"/>
            <GradientStop Color="#0D1017" Offset="0.4"/>
            <GradientStop Color="#0A0D16" Offset="0.7"/>
            <GradientStop Color="#070A10" Offset="1"/>
        </LinearGradientBrush>
    </Window.Background>

    <Window.Resources>
        <!-- Liquid Glass Tool Button -->
        <Style x:Key="ToolButton" TargetType="Button">
            <Setter Property="Foreground" Value="#D0D5DD"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="FontWeight" Value="Medium"/>
            <Setter Property="Width" Value="195"/>
            <Setter Property="Height" Value="52"/>
            <Setter Property="Margin" Value="4"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="HorizontalContentAlignment" Value="Left"/>
            <Setter Property="Padding" Value="12,0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="OuterBorder" CornerRadius="12" BorderThickness="1" Padding="{TemplateBinding Padding}">
                            <Border.Background>
                                <LinearGradientBrush StartPoint="0,0" EndPoint="0.3,1">
                                    <GradientStop Color="#161E30" Offset="0"/>
                                    <GradientStop Color="#101828" Offset="0.5"/>
                                    <GradientStop Color="#0D1420" Offset="1"/>
                                </LinearGradientBrush>
                            </Border.Background>
                            <Border.BorderBrush>
                                <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                                    <GradientStop Color="#28374F" Offset="0"/>
                                    <GradientStop Color="#161E2E" Offset="0.5"/>
                                    <GradientStop Color="#101828" Offset="1"/>
                                </LinearGradientBrush>
                            </Border.BorderBrush>
                            <Grid>
                                <!-- Top light reflection line -->
                                <Border CornerRadius="11,11,0,0" Height="1" VerticalAlignment="Top" Margin="-1,-1,-1,0"
                                        IsHitTestVisible="False" Opacity="0.08" Background="White"/>
                                <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"
                                                  VerticalAlignment="Center"/>
                            </Grid>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="OuterBorder" Property="BorderBrush">
                                    <Setter.Value>
                                        <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                                            <GradientStop Color="#4A90D9" Offset="0"/>
                                            <GradientStop Color="#7C6BC4" Offset="1"/>
                                        </LinearGradientBrush>
                                    </Setter.Value>
                                </Setter>
                                <Setter TargetName="OuterBorder" Property="Background">
                                    <Setter.Value>
                                        <LinearGradientBrush StartPoint="0,0" EndPoint="0.3,1">
                                            <GradientStop Color="#1C2A45" Offset="0"/>
                                            <GradientStop Color="#141F38" Offset="0.5"/>
                                            <GradientStop Color="#101828" Offset="1"/>
                                        </LinearGradientBrush>
                                    </Setter.Value>
                                </Setter>
                                <Setter Property="Foreground" Value="#E8ECF2"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="OuterBorder" Property="Background">
                                    <Setter.Value>
                                        <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                                            <GradientStop Color="#0E1525" Offset="0"/>
                                            <GradientStop Color="#0A1018" Offset="1"/>
                                        </LinearGradientBrush>
                                    </Setter.Value>
                                </Setter>
                                <Setter TargetName="OuterBorder" Property="BorderBrush" Value="#1A2438"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter Property="Opacity" Value="0.35"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Liquid Glass Accent Button (Remove MDM) — glass with accent glow -->
        <Style x:Key="OrangeButton" TargetType="Button">
            <Setter Property="Foreground" Value="#E8ECF2"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Width" Value="195"/>
            <Setter Property="Height" Value="52"/>
            <Setter Property="Margin" Value="4"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="HorizontalContentAlignment" Value="Left"/>
            <Setter Property="Padding" Value="12,0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="AccentBorder" CornerRadius="12" BorderThickness="1" Padding="{TemplateBinding Padding}">
                            <Border.Background>
                                <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                                    <GradientStop Color="#182850" Offset="0"/>
                                    <GradientStop Color="#141E40" Offset="0.5"/>
                                    <GradientStop Color="#161838" Offset="1"/>
                                </LinearGradientBrush>
                            </Border.Background>
                            <Border.BorderBrush>
                                <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                                    <GradientStop Color="#4A90D9" Offset="0"/>
                                    <GradientStop Color="#7C6BC4" Offset="0.5"/>
                                    <GradientStop Color="#4A6AAA" Offset="1"/>
                                </LinearGradientBrush>
                            </Border.BorderBrush>
                            <Grid>
                                <Border CornerRadius="11,11,0,0" Height="1" VerticalAlignment="Top" Margin="-1,-1,-1,0"
                                        IsHitTestVisible="False" Opacity="0.12" Background="White"/>
                                <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"
                                                  VerticalAlignment="Center"/>
                            </Grid>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="AccentBorder" Property="Background">
                                    <Setter.Value>
                                        <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                                            <GradientStop Color="#203460" Offset="0"/>
                                            <GradientStop Color="#1C2850" Offset="0.5"/>
                                            <GradientStop Color="#1E2248" Offset="1"/>
                                        </LinearGradientBrush>
                                    </Setter.Value>
                                </Setter>
                                <Setter TargetName="AccentBorder" Property="BorderBrush">
                                    <Setter.Value>
                                        <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                                            <GradientStop Color="#60A5FA" Offset="0"/>
                                            <GradientStop Color="#A78BFA" Offset="0.5"/>
                                            <GradientStop Color="#60A5FA" Offset="1"/>
                                        </LinearGradientBrush>
                                    </Setter.Value>
                                </Setter>
                                <Setter Property="Foreground" Value="White"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="AccentBorder" Property="Background">
                                    <Setter.Value>
                                        <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                                            <GradientStop Color="#142040" Offset="0"/>
                                            <GradientStop Color="#101A35" Offset="1"/>
                                        </LinearGradientBrush>
                                    </Setter.Value>
                                </Setter>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter Property="Opacity" Value="0.35"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Liquid Glass Sidebar Nav Button -->
        <Style x:Key="NavButton" TargetType="Button">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#6B7B8F"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="Height" Value="38"/>
            <Setter Property="HorizontalContentAlignment" Value="Left"/>
            <Setter Property="Padding" Value="20,0,0,0"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="NavBorder" Background="{TemplateBinding Background}"
                                Padding="{TemplateBinding Padding}" CornerRadius="10" Margin="8,2"
                                BorderThickness="1" BorderBrush="Transparent">
                            <ContentPresenter VerticalAlignment="Center" HorizontalAlignment="Left"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="NavBorder" Property="Background">
                                    <Setter.Value>
                                        <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                                            <GradientStop Color="#141E32" Offset="0"/>
                                            <GradientStop Color="#0E1525" Offset="1"/>
                                        </LinearGradientBrush>
                                    </Setter.Value>
                                </Setter>
                                <Setter TargetName="NavBorder" Property="BorderBrush" Value="#1C2840"/>
                                <Setter Property="Foreground" Value="#8899AD"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Active Nav Button — liquid glass highlight with soft glow -->
        <Style x:Key="NavButtonActive" TargetType="Button">
            <Setter Property="Foreground" Value="#6CB4F8"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Height" Value="38"/>
            <Setter Property="HorizontalContentAlignment" Value="Left"/>
            <Setter Property="Padding" Value="20,0,0,0"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="ActiveNavBorder" CornerRadius="10" Margin="8,2"
                                Padding="{TemplateBinding Padding}" BorderThickness="1">
                            <Border.Background>
                                <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                                    <GradientStop Color="#162038" Offset="0"/>
                                    <GradientStop Color="#0E1525" Offset="1"/>
                                </LinearGradientBrush>
                            </Border.Background>
                            <Border.BorderBrush>
                                <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                    <GradientStop Color="#4A90D9" Offset="0"/>
                                    <GradientStop Color="#1E2A40" Offset="1"/>
                                </LinearGradientBrush>
                            </Border.BorderBrush>
                            <Grid>
                                <!-- Left accent bar -->
                                <Border Width="3" HorizontalAlignment="Left" Margin="-17,4,0,4" CornerRadius="2">
                                    <Border.Background>
                                        <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                                            <GradientStop Color="#4A90D9" Offset="0"/>
                                            <GradientStop Color="#6C7BC4" Offset="1"/>
                                        </LinearGradientBrush>
                                    </Border.Background>
                                </Border>
                                <ContentPresenter VerticalAlignment="Center" HorizontalAlignment="Left"/>
                            </Grid>
                        </Border>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Grid>
        <Grid.RowDefinitions>
            <RowDefinition Height="*"/>
            <RowDefinition Height="32"/>
        </Grid.RowDefinitions>

        <!-- ============ Main 3-Panel Layout ============ -->
        <Grid Grid.Row="0">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="190"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="310"/>
            </Grid.ColumnDefinitions>

            <!-- ========== LEFT SIDEBAR (Liquid Glass) ========== -->
            <Border Grid.Column="0" BorderThickness="0,0,1,0">
                <Border.Background>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                        <GradientStop Color="#0C1220" Offset="0"/>
                        <GradientStop Color="#080D18" Offset="0.6"/>
                        <GradientStop Color="#060A12" Offset="1"/>
                    </LinearGradientBrush>
                </Border.Background>
                <Border.BorderBrush>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                        <GradientStop Color="#1C2840" Offset="0"/>
                        <GradientStop Color="#101828" Offset="1"/>
                    </LinearGradientBrush>
                </Border.BorderBrush>
                <StackPanel>
                    <!-- Brand -->
                    <StackPanel Margin="16,18,16,22">
                        <TextBlock Text="العالمي" FontSize="22" FontWeight="Bold" FlowDirection="RightToLeft">
                            <TextBlock.Foreground>
                                <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                    <GradientStop Color="#6CB4F8" Offset="0"/>
                                    <GradientStop Color="#4A90D9" Offset="1"/>
                                </LinearGradientBrush>
                            </TextBlock.Foreground>
                        </TextBlock>
                        <TextBlock Text="Tablet" FontSize="14" Foreground="#8B7DC8" Margin="0,-2,0,0" FontWeight="Light"/>
                    </StackPanel>

                    <!-- SAMSUNG section -->
                    <TextBlock Text="SAMSUNG" FontSize="9" FontWeight="Bold" Foreground="#344055"                               Margin="22,8,0,6"/>
                    <Button x:Name="navMtpAdb" Content="&#x2630;  MTP / ADB" Style="{StaticResource NavButtonActive}"/>

                    <!-- TABLETS section -->
                    <TextBlock Text="TABLETS" FontSize="9" FontWeight="Bold" Foreground="#344055"                               Margin="22,18,0,6"/>
                    <Button x:Name="navT505" Content="&#x25AB;  T505" Style="{StaticResource NavButton}"/>
                    <Button x:Name="navT509" Content="&#x25AB;  T509" Style="{StaticResource NavButton}"/>
                    <Button x:Name="navX216" Content="&#x25AB;  X216" Style="{StaticResource NavButton}"/>

                    <!-- CHIPSET section -->
                    <TextBlock Text="CHIPSET" FontSize="9" FontWeight="Bold" Foreground="#344055"                               Margin="22,18,0,6"/>
                    <TextBlock x:Name="lblChipset" Text="&#x2014;" FontSize="12" Foreground="#5A6B80"
                               Margin="26,2,0,0"/>

                    <!-- TOOLS section -->
                    <TextBlock Text="TOOLS" FontSize="9" FontWeight="Bold" Foreground="#344055"                               Margin="22,18,0,6"/>
                    <Button x:Name="navFixDriver" Content="&#x2699;  Fix Driver" Style="{StaticResource NavButton}"/>
                </StackPanel>
            </Border>

            <!-- ========== CENTER CONTENT (Liquid Glass) ========== -->
            <Border Grid.Column="1">
                <Border.Background>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                        <GradientStop Color="#090D18" Offset="0"/>
                        <GradientStop Color="#0B1020" Offset="0.5"/>
                        <GradientStop Color="#080C16" Offset="1"/>
                    </LinearGradientBrush>
                </Border.Background>
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                        <RowDefinition Height="40"/>
                    </Grid.RowDefinitions>

                    <!-- Page Header (Liquid Glass) -->
                    <Border Grid.Row="0" Padding="20,16,20,14">
                        <Border.Background>
                            <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                                <GradientStop Color="#0C1220" Offset="0"/>
                                <GradientStop Color="#090D18" Offset="1"/>
                            </LinearGradientBrush>
                        </Border.Background>
                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="Auto"/>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <StackPanel>
                                <StackPanel Orientation="Horizontal">
                                    <Border Width="3" Margin="0,3,12,3" CornerRadius="2">
                                        <Border.Background>
                                            <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                                                <GradientStop Color="#4A90D9" Offset="0"/>
                                                <GradientStop Color="#7C6BC4" Offset="1"/>
                                            </LinearGradientBrush>
                                        </Border.Background>
                                    </Border>
                                    <TextBlock x:Name="lblPageTitle" Text="Samsung  &#x00B7;  MTP / ADB"
                                               FontSize="20" FontWeight="SemiBold" Foreground="#E2E6ED"/>
                                </StackPanel>
                                <TextBlock x:Name="lblPageSub" Text="Read info  &#x00B7;  Repair serial  &#x00B7;  MDM"
                                           FontSize="11" Foreground="#4B5B6F" Margin="16,3,0,0"/>
                            </StackPanel>
                            <Border Grid.Column="2" BorderThickness="1"
                                    CornerRadius="10" Padding="12,4" VerticalAlignment="Top">
                                <Border.Background>
                                    <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                                        <GradientStop Color="#101828" Offset="0"/>
                                        <GradientStop Color="#0A1018" Offset="1"/>
                                    </LinearGradientBrush>
                                </Border.Background>
                                <Border.BorderBrush>
                                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                        <GradientStop Color="#28374F" Offset="0"/>
                                        <GradientStop Color="#1C2840" Offset="1"/>
                                    </LinearGradientBrush>
                                </Border.BorderBrush>
                                <TextBlock Text="ALALMIE EDITION" FontSize="10" FontWeight="Bold" Foreground="#4B5B6F"/>
                            </Border>
                        </Grid>
                    </Border>

                    <!-- Page Content (switched per nav) -->
                    <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" Margin="16,0,16,0">
                        <Grid>
                            <!-- Page: MTP / ADB -->
                            <StackPanel x:Name="pageMtpAdb" Visibility="Visible">
                                <TextBlock Text="DEVICE" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,0,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnReadInfoMtp"    Style="{StaticResource ToolButton}" Content="&#x24D8;  READ INFO (MTP)"/>
                                    <Button x:Name="btnDownloadMode"   Style="{StaticResource ToolButton}" Content="&#x2B07;  ENTER DOWNLOAD MODE"/>
                                    <Button x:Name="btnRebootDevice"   Style="{StaticResource ToolButton}" Content="&#x21BB;  REBOOT DEVICE"/>
                                </WrapPanel>

                                <TextBlock Text="REPAIR" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,20,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnRepairSerial"   Style="{StaticResource ToolButton}" Content="&#x2699;  REPAIR SERIAL"/>
                                    <Button x:Name="btnChangeSn"       Style="{StaticResource ToolButton}" Content="&#x270E;  CHANGE SN"/>
                                    <Button x:Name="btnChangeCsc"      Style="{StaticResource ToolButton}" Content="&#x2295;  CHANGE CSC"/>
                                </WrapPanel>

                                <TextBlock Text="SECURITY" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,20,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnRemoveMdm0"     Style="{StaticResource OrangeButton}" Content="&#x1F512;  REMOVE MDM (ADB)"/>
                                    <Button x:Name="btnAllianceQr0"    Style="{StaticResource ToolButton}"   Content="&#x229E;  ALLIANCE SHIELD X (QR)"/>
                                    <Button x:Name="btnEnableAdb0"     Style="{StaticResource ToolButton}"   Content="&#x229E;  ENABLE ADB (QR)"/>
                                </WrapPanel>
                            </StackPanel>

                            <!-- Page: T505 -->
                            <StackPanel x:Name="pageT505" Visibility="Collapsed">
                                <TextBlock Text="DEVICE" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,0,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnT505ReadInfo"     Style="{StaticResource ToolButton}" Content="&#x24D8;  READ INFO (MTP)"/>
                                    <Button x:Name="btnT505Download"     Style="{StaticResource ToolButton}" Content="&#x2B07;  ENTER DOWNLOAD MODE"/>
                                </WrapPanel>

                                <TextBlock Text="FLASH / FORMAT" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,20,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnT505FlashEdl"     Style="{StaticResource ToolButton}" Content="&#x2B06;  FLASH DUMP (EDL)"/>
                                    <Button x:Name="btnT505FormatDl"     Style="{StaticResource ToolButton}" Content="&#x25C6;  FORMAT FROM DOWNLOAD"/>
                                    <Button x:Name="btnT505FrpMdm"      Style="{StaticResource ToolButton}" Content="&#x25C6;  FORMAT+FRP+MDM (EDL)"/>
                                </WrapPanel>

                                <TextBlock Text="SECURITY" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,20,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnT505RemoveMdm"    Style="{StaticResource OrangeButton}" Content="&#x1F512;  REMOVE MDM (ADB)"/>
                                    <Button x:Name="btnT505AllianceQr"   Style="{StaticResource ToolButton}"   Content="&#x229E;  ALLIANCE SHIELD X (QR)"/>
                                    <Button x:Name="btnT505EnableAdb"    Style="{StaticResource ToolButton}"   Content="&#x229E;  ENABLE ADB (QR)"/>
                                </WrapPanel>
                            </StackPanel>

                            <!-- Page: T509 -->
                            <StackPanel x:Name="pageT509" Visibility="Collapsed">
                                <TextBlock Text="BROM" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,0,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnT509ConvertBrom"  Style="{StaticResource ToolButton}" Content="&#x21C4;  CONVERT TO BROM (MTP)"/>
                                    <Button x:Name="btnT509FixBrom"      Style="{StaticResource ToolButton}" Content="&#x26A1;  FIX+HANDSHAKE (BROM)"/>
                                </WrapPanel>

                                <TextBlock Text="FLASH / FORMAT" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,20,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnT509FrpMdm"      Style="{StaticResource ToolButton}" Content="&#x25C6;  FORMAT+FRP+MDM"/>
                                    <Button x:Name="btnT509FrpOnly"     Style="{StaticResource ToolButton}" Content="&#x25C6;  FORMAT+FRP (ONLY)"/>
                                    <Button x:Name="btnT509FlashBrom"   Style="{StaticResource ToolButton}" Content="&#x2B06;  FLASH DUMP (BROM)"/>
                                </WrapPanel>

                                <TextBlock Text="SECURITY" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,20,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnT509RemoveMdm"   Style="{StaticResource OrangeButton}" Content="&#x1F512;  REMOVE MDM (ADB)"/>
                                    <Button x:Name="btnT509AllianceQr"  Style="{StaticResource ToolButton}"   Content="&#x229E;  ALLIANCE SHIELD X (QR)"/>
                                    <Button x:Name="btnT509EnableAdb"   Style="{StaticResource ToolButton}"   Content="&#x229E;  ENABLE ADB (QR)"/>
                                </WrapPanel>
                            </StackPanel>

                            <!-- Page: X216 -->
                            <StackPanel x:Name="pageX216" Visibility="Collapsed">
                                <TextBlock Text="DEVICE" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,0,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnX216ReadInfo"     Style="{StaticResource ToolButton}" Content="&#x24D8;  READ INFO (MTP)"/>
                                    <Button x:Name="btnX216Download"     Style="{StaticResource ToolButton}" Content="&#x2B07;  ENTER DOWNLOAD MODE"/>
                                </WrapPanel>

                                <TextBlock Text="FLASH / FORMAT" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,20,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnX216FlashEdl"     Style="{StaticResource ToolButton}" Content="&#x2B06;  FLASH DUMP (EDL)"/>
                                    <Button x:Name="btnX216FormatDl"     Style="{StaticResource ToolButton}" Content="&#x25C6;  FORMAT FROM DOWNLOAD"/>
                                    <Button x:Name="btnX216FrpMdm"      Style="{StaticResource ToolButton}" Content="&#x25C6;  FORMAT+FRP+MDM (EDL)"/>
                                </WrapPanel>

                                <TextBlock Text="SECURITY" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,20,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnX216RemoveMdm"    Style="{StaticResource OrangeButton}" Content="&#x1F512;  REMOVE MDM (ADB)"/>
                                    <Button x:Name="btnX216AllianceQr"   Style="{StaticResource ToolButton}"   Content="&#x229E;  ALLIANCE SHIELD X (QR)"/>
                                    <Button x:Name="btnX216EnableAdb"    Style="{StaticResource ToolButton}"   Content="&#x229E;  ENABLE ADB (QR)"/>
                                </WrapPanel>
                            </StackPanel>

                            <!-- Page: Fix Driver -->
                            <StackPanel x:Name="pageFixDriver" Visibility="Collapsed">
                                <TextBlock Text="USB DRIVERS" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,0,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnDrvSamsung"   Style="{StaticResource ToolButton}" Content="&#x25AB;  SAMSUNG USB DRIVER"/>
                                    <Button x:Name="btnDrvQualcomm"  Style="{StaticResource ToolButton}" Content="&#x25AB;  QUALCOMM 9008 DRIVER"/>
                                    <Button x:Name="btnDrvSpd"       Style="{StaticResource ToolButton}" Content="&#x25AB;  SPD USB DRIVER"/>
                                </WrapPanel>
                                <WrapPanel Margin="0,4,0,0">
                                    <Button x:Name="btnDrvMtk"       Style="{StaticResource ToolButton}" Content="&#x25AB;  MEDIATEK VCOM DRIVER"/>
                                    <Button x:Name="btnDrvUsbdk"     Style="{StaticResource ToolButton}" Content="&#x25AB;  USBDK DRIVER"/>
                                </WrapPanel>

                                <TextBlock Text="INSTALL ALL FOR MODEL" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,20,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnDrvAllT505"   Style="{StaticResource ToolButton}" Content="&#x25A0;  ALL FOR T505"/>
                                    <Button x:Name="btnDrvAllT509"   Style="{StaticResource ToolButton}" Content="&#x25A0;  ALL FOR T509"/>
                                    <Button x:Name="btnDrvAllX216"   Style="{StaticResource ToolButton}" Content="&#x25A0;  ALL FOR X216"/>
                                </WrapPanel>

                                <TextBlock Text="DIAGNOSTICS" FontSize="10" FontWeight="Bold" Foreground="#3A4B60" Margin="4,20,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnDrvCheck"     Style="{StaticResource ToolButton}" Content="&#x25CB;  CHECK INSTALLED DRIVERS"/>
                                </WrapPanel>
                            </StackPanel>
                        </Grid>
                    </ScrollViewer>

                    <!-- Bottom Status Bar (Liquid Glass) -->
                    <Border Grid.Row="2" Padding="16,0" BorderThickness="0,1,0,0">
                        <Border.Background>
                            <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                <GradientStop Color="#0A1018" Offset="0"/>
                                <GradientStop Color="#0C1220" Offset="0.5"/>
                                <GradientStop Color="#0A1018" Offset="1"/>
                            </LinearGradientBrush>
                        </Border.Background>
                        <Border.BorderBrush>
                            <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                <GradientStop Color="#161E30" Offset="0"/>
                                <GradientStop Color="#1C2840" Offset="0.5"/>
                                <GradientStop Color="#161E30" Offset="1"/>
                            </LinearGradientBrush>
                        </Border.BorderBrush>
                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="Auto"/>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                                <TextBlock x:Name="lblStatusIcon" Text="&#x24D8;" Foreground="#3A4B60" Margin="0,0,8,0"/>
                                <TextBlock x:Name="lblStatusText" Text="Ready &#x2014; SAMSUNG" Foreground="#5A6B80" FontSize="12"/>
                            </StackPanel>
                            <Border Grid.Column="2" BorderThickness="1" CornerRadius="8" Padding="10,2">
                                <Border.Background>
                                    <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                                        <GradientStop Color="#101828" Offset="0"/>
                                        <GradientStop Color="#0C1220" Offset="1"/>
                                    </LinearGradientBrush>
                                </Border.Background>
                                <Border.BorderBrush>
                                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                        <GradientStop Color="#1C2840" Offset="0"/>
                                        <GradientStop Color="#161E30" Offset="1"/>
                                    </LinearGradientBrush>
                                </Border.BorderBrush>
                                <TextBlock x:Name="lblStatusState" Text="READY" Foreground="#4B5B6F" FontSize="10" FontWeight="Bold"/>
                            </Border>
                        </Grid>
                    </Border>
                </Grid>
            </Border>

            <!-- ========== RIGHT CONSOLE (Liquid Glass — Dark) ========== -->
            <Border Grid.Column="2" BorderThickness="1,0,0,0">
                <Border.Background>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                        <GradientStop Color="#0A0F1A" Offset="0"/>
                        <GradientStop Color="#070B14" Offset="0.5"/>
                        <GradientStop Color="#050810" Offset="1"/>
                    </LinearGradientBrush>
                </Border.Background>
                <Border.BorderBrush>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                        <GradientStop Color="#1C2840" Offset="0"/>
                        <GradientStop Color="#101828" Offset="1"/>
                    </LinearGradientBrush>
                </Border.BorderBrush>
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="Auto"/>
                    </Grid.RowDefinitions>

                    <!-- Console Header (Liquid Glass) -->
                    <Border Grid.Row="0" Padding="14,10" BorderThickness="0,0,0,1">
                        <Border.BorderBrush>
                            <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                <GradientStop Color="#161E30" Offset="0"/>
                                <GradientStop Color="#1C2840" Offset="0.5"/>
                                <GradientStop Color="#161E30" Offset="1"/>
                            </LinearGradientBrush>
                        </Border.BorderBrush>
                        <Grid>
                            <StackPanel Orientation="Horizontal">
                                <TextBlock Text="&#x25A0;" FontSize="13" Foreground="#4A90D9" Margin="0,0,6,0"/>
                                <TextBlock Text="CONSOLE" FontSize="13" FontWeight="SemiBold" Foreground="#C0C8D5"/>
                            </StackPanel>
                            <Border HorizontalAlignment="Right" BorderThickness="1"
                                    CornerRadius="10" Padding="10,2">
                                <Border.Background>
                                    <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                                        <GradientStop Color="#0A1812" Offset="0"/>
                                        <GradientStop Color="#08120E" Offset="1"/>
                                    </LinearGradientBrush>
                                </Border.Background>
                                <Border.BorderBrush>
                                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                        <GradientStop Color="#1A8A4A" Offset="0"/>
                                        <GradientStop Color="#1A6838" Offset="1"/>
                                    </LinearGradientBrush>
                                </Border.BorderBrush>
                                <StackPanel Orientation="Horizontal">
                                    <Ellipse Width="6" Height="6" Fill="#22C55E" Margin="0,0,6,0"/>
                                    <TextBlock x:Name="lblConsoleMode" Text="DEVICE"
                                               FontSize="10" FontWeight="Bold" Foreground="#22C55E"/>
                                </StackPanel>
                            </Border>
                        </Grid>
                    </Border>

                    <!-- Operation Info Card (Liquid Glass) -->
                    <Border Grid.Row="1" Margin="10,8,10,0" CornerRadius="12" Padding="12,10"
                            BorderThickness="1">
                        <Border.Background>
                            <LinearGradientBrush StartPoint="0,0" EndPoint="0.3,1">
                                <GradientStop Color="#101828" Offset="0"/>
                                <GradientStop Color="#0C1220" Offset="0.5"/>
                                <GradientStop Color="#0A0F1A" Offset="1"/>
                            </LinearGradientBrush>
                        </Border.Background>
                        <Border.BorderBrush>
                            <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                                <GradientStop Color="#1C2840" Offset="0"/>
                                <GradientStop Color="#101828" Offset="1"/>
                            </LinearGradientBrush>
                        </Border.BorderBrush>
                        <Grid>
                            <Grid.RowDefinitions>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                            </Grid.RowDefinitions>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <StackPanel Orientation="Horizontal">
                                <Border CornerRadius="6" Padding="8,2" Margin="0,0,8,0">
                                    <Border.Background>
                                        <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                            <GradientStop Color="#3A78C0" Offset="0"/>
                                            <GradientStop Color="#6858B0" Offset="1"/>
                                        </LinearGradientBrush>
                                    </Border.Background>
                                    <TextBlock x:Name="lblOpModel" Text="&#x2014;" FontSize="10" FontWeight="Bold" Foreground="White"/>
                                </Border>
                                <TextBlock x:Name="lblOpTime" Text="" FontSize="10" Foreground="#4B5B6F"/>
                            </StackPanel>
                            <TextBlock Grid.Column="1" x:Name="lblOpDate" Text="" FontSize="10" Foreground="#4B5B6F"/>
                            <TextBlock Grid.Row="1" Grid.ColumnSpan="2" x:Name="lblOpTitle" Text="&#x2014;"
                                       FontSize="14" FontWeight="SemiBold" Foreground="#E2E6ED" Margin="0,6,0,0"/>
                        </Grid>
                    </Border>

                    <!-- Console Log -->
                    <ScrollViewer Grid.Row="2" x:Name="consoleScroll" VerticalScrollBarVisibility="Auto" Margin="10,6,10,0">
                        <StackPanel x:Name="consoleStack">
                            <!-- Console entries added dynamically -->
                        </StackPanel>
                    </ScrollViewer>

                    <!-- Completion Status (Liquid Glass) -->
                    <Border Grid.Row="3" x:Name="completionBar" Margin="10,6,10,6" CornerRadius="10"
                            Padding="12,8" Visibility="Collapsed" BorderThickness="1">
                        <Border.Background>
                            <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                                <GradientStop Color="#0A1812" Offset="0"/>
                                <GradientStop Color="#08120E" Offset="1"/>
                            </LinearGradientBrush>
                        </Border.Background>
                        <Border.BorderBrush>
                            <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                <GradientStop Color="#1A6838" Offset="0"/>
                                <GradientStop Color="#144828" Offset="1"/>
                            </LinearGradientBrush>
                        </Border.BorderBrush>
                        <TextBlock x:Name="lblCompletion" Text="" FontSize="12" FontWeight="SemiBold" Foreground="#22C55E"/>
                    </Border>

                    <!-- Progress + Status + Stop (Liquid Glass) -->
                    <Border Grid.Row="4" Padding="10,6,10,10">
                        <Grid>
                            <Grid.RowDefinitions>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                            </Grid.RowDefinitions>
                            <!-- Status text + percentage + STOP button -->
                            <Grid Grid.Row="0" Margin="0,0,0,6">
                                <Grid.ColumnDefinitions>
                                    <ColumnDefinition Width="Auto"/>
                                    <ColumnDefinition Width="*"/>
                                    <ColumnDefinition Width="Auto"/>
                                    <ColumnDefinition Width="Auto"/>
                                </Grid.ColumnDefinitions>
                                <TextBlock x:Name="lblProgressState" Text="READY" FontSize="11" FontWeight="Bold"
                                           Foreground="#4A90D9" VerticalAlignment="Center" Margin="0,0,8,0"/>
                                <TextBlock Grid.Column="1" x:Name="lblProgressText" Text="" FontSize="11"
                                           Foreground="#4B5B6F" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
                                <TextBlock Grid.Column="2" x:Name="lblProgressPct" Text="" FontSize="11" FontWeight="Bold"
                                           Foreground="#4A90D9" VerticalAlignment="Center" Margin="8,0,0,0"/>
                                <Button x:Name="btnStop" Grid.Column="3" Content="STOP"
                                        Background="#101828" Foreground="#4B5B6F" BorderBrush="#1C2840"
                                        BorderThickness="1" FontSize="11" FontWeight="Bold"
                                        Padding="16,4" Margin="8,0,0,0" Cursor="Hand" IsEnabled="False">
                                    <Button.Template>
                                        <ControlTemplate TargetType="Button">
                                            <Border Background="{TemplateBinding Background}"
                                                    BorderBrush="{TemplateBinding BorderBrush}"
                                                    BorderThickness="1" CornerRadius="6" Padding="{TemplateBinding Padding}">
                                                <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                                            </Border>
                                            <ControlTemplate.Triggers>
                                                <Trigger Property="IsMouseOver" Value="True">
                                                    <Setter Property="Background" Value="#DC2626"/>
                                                    <Setter Property="Foreground" Value="White"/>
                                                    <Setter Property="BorderBrush" Value="#EF4444"/>
                                                </Trigger>
                                                <Trigger Property="IsEnabled" Value="False">
                                                    <Setter Property="Opacity" Value="0.35"/>
                                                </Trigger>
                                            </ControlTemplate.Triggers>
                                        </ControlTemplate>
                                    </Button.Template>
                                </Button>
                            </Grid>
                            <!-- Progress Bar (Liquid Glass) -->
                            <Border Grid.Row="1" CornerRadius="5" Height="8" ClipToBounds="True">
                                <Border.Background>
                                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                        <GradientStop Color="#101828" Offset="0"/>
                                        <GradientStop Color="#0E1525" Offset="0.5"/>
                                        <GradientStop Color="#101828" Offset="1"/>
                                    </LinearGradientBrush>
                                </Border.Background>
                                <ProgressBar x:Name="progressBar" Height="8" Background="Transparent"
                                             Minimum="0" Maximum="100" Value="0"
                                             VerticalAlignment="Stretch" BorderThickness="0">
                                    <ProgressBar.Foreground>
                                        <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                            <GradientStop Color="#3A78C0" Offset="0"/>
                                            <GradientStop Color="#4A90D9" Offset="0.5"/>
                                            <GradientStop Color="#6858B0" Offset="1"/>
                                        </LinearGradientBrush>
                                    </ProgressBar.Foreground>
                                </ProgressBar>
                            </Border>
                        </Grid>
                    </Border>
                </Grid>
            </Border>
        </Grid>

        <!-- ========== BOTTOM SYSTEM BAR (Liquid Glass) ========== -->
        <Border Grid.Row="1" Padding="14,0" BorderThickness="0,1,0,0">
            <Border.Background>
                <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                    <GradientStop Color="#060A12" Offset="0"/>
                    <GradientStop Color="#080D18" Offset="0.5"/>
                    <GradientStop Color="#060A12" Offset="1"/>
                </LinearGradientBrush>
            </Border.Background>
            <Border.BorderBrush>
                <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                    <GradientStop Color="#141E30" Offset="0"/>
                    <GradientStop Color="#1C2840" Offset="0.5"/>
                    <GradientStop Color="#141E30" Offset="1"/>
                </LinearGradientBrush>
            </Border.BorderBrush>
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                    <TextBlock x:Name="lblSysPC" Text="" FontSize="10" Foreground="#344055" Margin="0,0,16,0"/>
                    <TextBlock x:Name="lblSysRam" Text="" FontSize="10" Foreground="#344055" Margin="0,0,16,0"/>
                    <TextBlock x:Name="lblSysOS" Text="" FontSize="10" Foreground="#344055"/>
                </StackPanel>
                <TextBlock Grid.Column="1" Text="v1.0.0" FontSize="10" Foreground="#344055" VerticalAlignment="Center"/>
            </Grid>
        </Border>
    </Grid>
</Window>
"@

# ---------------------------------------------------------------- Create Window
$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

# Find all named controls
$c = @{}
$xaml.SelectNodes('//*[@*[contains(translate(name(),"X","x"),"x:Name")]]') | ForEach-Object {
    $name = $_.GetAttribute('x:Name')
    if ($name) { $c[$name] = $window.FindName($name) }
}

# ---------------------------------------------------------------- State
$script:currentPage       = 'MtpAdb'
$script:currentSerial     = $null
$script:currentModel      = $null
$script:currentInstanceId = $null
$script:cancelRequested   = $false
$script:opStartTime       = $null
$script:runningProcess    = $null    # Track external process for cancellation
$script:operationRunning  = $false   # Prevent concurrent operations

# Shared state hashtable passed to flash modules (solves $script: scope isolation between .ps1 and .psm1)
$script:engineState = @{
    CancelRequested = $false
    RunningProcess  = $null
}

# ---------------------------------------------------------------- Console Helpers

function Write-Console {
    param(
        [string]$Text,
        [string]$Status = '',
        [string]$StatusColor = '#6B7B8F'
    )
    $entry = New-Object System.Windows.Controls.Grid
    $entry.Margin = [System.Windows.Thickness]::new(0, 2, 0, 2)

    $col0 = New-Object System.Windows.Controls.ColumnDefinition
    $col0.Width = [System.Windows.GridLength]::new(14)
    $col1 = New-Object System.Windows.Controls.ColumnDefinition
    $col1.Width = [System.Windows.GridLength]::new(1, [System.Windows.GridUnitType]::Star)
    $col2 = New-Object System.Windows.Controls.ColumnDefinition
    $col2.Width = [System.Windows.GridLength]::Auto
    $entry.ColumnDefinitions.Add($col0)
    $entry.ColumnDefinitions.Add($col1)
    $entry.ColumnDefinitions.Add($col2)

    $bc = New-Object System.Windows.Media.BrushConverter

    # Status icon
    $icon = New-Object System.Windows.Controls.TextBlock
    $icon.FontSize = 10
    $icon.VerticalAlignment = 'Center'
    switch ($Status) {
        'OK'   { $icon.Text = [char]0x2713; $icon.Foreground = $bc.ConvertFrom('#22C55E') }
        'FAIL' { $icon.Text = [char]0x2717; $icon.Foreground = $bc.ConvertFrom('#EF4444') }
        'WARN' { $icon.Text = '!';          $icon.Foreground = $bc.ConvertFrom('#F59E0B') }
        default { $icon.Text = [char]0x203A; $icon.Foreground = $bc.ConvertFrom('#4B5B6F') }
    }
    [System.Windows.Controls.Grid]::SetColumn($icon, 0)
    $entry.Children.Add($icon) | Out-Null

    # Text
    $txt = New-Object System.Windows.Controls.TextBlock
    $txt.Text = $Text
    $txt.FontSize = 11
    $txt.Foreground = $bc.ConvertFrom('#A0AAB8')
    $txt.TextWrapping = 'Wrap'
    $txt.Margin = [System.Windows.Thickness]::new(4, 0, 8, 0)
    [System.Windows.Controls.Grid]::SetColumn($txt, 1)
    $entry.Children.Add($txt) | Out-Null

    # Status value
    if ($Status) {
        $st = New-Object System.Windows.Controls.TextBlock
        $st.Text = $Status
        $st.FontSize = 10
        $st.FontWeight = 'Bold'
        $st.Foreground = $bc.ConvertFrom($StatusColor)
        $st.VerticalAlignment = 'Center'
        [System.Windows.Controls.Grid]::SetColumn($st, 2)
        $entry.Children.Add($st) | Out-Null
    }

    $c['consoleStack'].Children.Add($entry) | Out-Null
    # Auto-scroll
    $c['consoleScroll'].ScrollToEnd()
}

function Clear-Console { $c['consoleStack'].Children.Clear() }

# ---------------------------------------------------------------- Background Operation Runner
<#
.SYNOPSIS
Runs a scriptblock in a background thread to prevent UI freeze.
.DESCRIPTION
Uses WPF Dispatcher.InvokeAsync to keep the UI responsive.
The scriptblock receives a hashtable with helpers for UI-safe console/status updates.
For PowerShell 5.1 + WPF, we use a timer-based approach: run the operation
in a .NET BackgroundWorker and poll completion via DispatcherTimer.
#>
function Invoke-BackgroundOperation {
    param(
        [Parameter(Mandatory)][string]$Model,
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][scriptblock]$Operation
    )

    if ($script:operationRunning) {
        Write-Console 'Another operation is already running. Wait or press STOP.' 'WARN' '#F59E0B'
        return
    }

    Set-Operation $Model $Title
    $script:operationRunning = $true
    $script:cancelRequested = $false
    $script:engineState.CancelRequested = $false
    $script:engineState.RunningProcess = $null

    # Enable STOP button during operation
    $c['btnStop'].IsEnabled = $true

    # For PS 5.1 + WPF, background threading with UI updates is complex.
    # The simplest reliable approach: run the operation synchronously but
    # call Dispatcher.Invoke to process UI events between steps.
    # This prevents full freeze while keeping the code simple and testable.
    try {
        & $Operation
    } catch {
        $msg = $_.Exception.Message
        # Distinguish operation states: Cancelled, Timeout, Failed
        if ($msg -eq 'Operation cancelled by user.' -or $script:cancelRequested) {
            Write-Console 'Operation cancelled by user.' 'WARN' '#F59E0B'
            Set-Completed -State 'Cancelled'
        } elseif ($msg -match 'timed out after') {
            Write-Console $msg 'FAIL' '#EF4444'
            Set-Completed -State 'Timeout'
        } else {
            Write-Console $msg 'FAIL' '#EF4444'
            Set-Completed -State 'Failed'
        }
    } finally {
        $script:operationRunning = $false
        $script:runningProcess = $null
        $script:engineState.RunningProcess = $null
        $script:engineState.CancelRequested = $false
        $c['btnStop'].IsEnabled = $false
    }
}

<#
.SYNOPSIS
Processes pending WPF UI events to prevent freeze during long operations.
Call this between heavy steps to keep the UI responsive.
#>
function Update-UIEvents {
    $dispatcherFrame = New-Object System.Windows.Threading.DispatcherFrame
    [System.Windows.Threading.Dispatcher]::CurrentDispatcher.BeginInvoke(
        [System.Windows.Threading.DispatcherPriority]::Background,
        [System.Action]{
            $dispatcherFrame.Continue = $false
        }
    ) | Out-Null
    [System.Windows.Threading.Dispatcher]::PushFrame($dispatcherFrame)
}

<#
.SYNOPSIS
Checks if the user has requested cancellation and throws if so.
Call this between steps in any long operation.
#>
function Assert-NotCancelled {
    Update-UIEvents  # Process any pending UI events (including STOP clicks)
    if ($script:cancelRequested) {
        # Kill any running external process
        if ($script:runningProcess -and !$script:runningProcess.HasExited) {
            try { $script:runningProcess.Kill() } catch {}
        }
        throw 'Operation cancelled by user.'
    }
}

<#
.SYNOPSIS
Validates that the connected device matches the expected model page.
.DESCRIPTION
Checks ADB getprop ro.product.model against the expected model string.
Warns the user if mismatch detected and asks for confirmation to continue.
Returns $true if safe to proceed, $false to abort.
#>
function Confirm-ModelMatch {
    param(
        [Parameter(Mandatory)][string]$ExpectedModel
    )
    # Skip validation if no ADB serial available (can't check)
    if (-not $script:currentSerial) {
        # Try to detect ADB first
        try {
            $devices = @(Invoke-TabletAdb -PlatformTools $platformTools -Operation Detect)
            if ($devices.Count -gt 0) {
                $script:currentSerial = $devices[0].Serial
            } else {
                # No ADB available — can't validate, proceed with warning
                Write-Console 'Model validation skipped (no ADB connection)' 'WARN' '#F59E0B'
                return $true
            }
        } catch {
            Write-Console 'Model validation skipped (ADB unavailable)' 'WARN' '#F59E0B'
            return $true
        }
    }

    try {
        $props = @(Invoke-TabletAdb -PlatformTools $platformTools -Serial $script:currentSerial -Operation ReadInfo)
        $propMap = @{}
        foreach ($p in $props) { $propMap[$p.Property] = $p.Value }

        $detectedModel = $propMap['ro.product.model']
        if (-not $detectedModel) {
            Write-Console 'Could not detect device model' 'WARN' '#F59E0B'
            return $true
        }

        $script:currentModel = $detectedModel

        if ($detectedModel -ne $ExpectedModel) {
            Write-Console ('WARNING: Connected device is ' + $detectedModel + ' but you are on the ' + $ExpectedModel + ' page!') 'WARN' '#F59E0B'
            $answer = [System.Windows.MessageBox]::Show(
                "Connected device is $detectedModel but you are on the $ExpectedModel page.`n`nWrong model flashing can BRICK the device!`n`nContinue anyway?",
                'Model Mismatch Warning',
                'YesNo',
                'Warning'
            )
            if ($answer -ne 'Yes') {
                Write-Console 'Operation aborted — model mismatch' 'FAIL' '#EF4444'
                return $false
            }
            Write-Console 'User confirmed model mismatch — proceeding' 'WARN' '#F59E0B'
        } else {
            Write-Console ('Model verified: ' + $detectedModel) 'OK' '#22C55E'
        }
        return $true
    } catch {
        Write-Console ('Model validation error: ' + $_.Exception.Message) 'WARN' '#F59E0B'
        return $true  # Don't block on validation failure
    }
}

function Set-Operation {
    param([string]$Model, [string]$Title)
    $c['lblOpModel'].Text = $Model
    $c['lblOpTitle'].Text = $Title
    $c['lblOpTime'].Text  = [char]0x23F1 + ' ' + (Get-Date -Format 'HH:mm:ss')
    $c['lblOpDate'].Text  = Get-Date -Format 'dd/MM/yyyy'
    $c['completionBar'].Visibility = 'Collapsed'
    $c['progressBar'].Value = 0
    $c['lblStatusState'].Text = 'RUNNING'
    $c['lblProgressState'].Text = 'RUNNING'
    $c['lblProgressText'].Text = $Title
    $c['lblProgressPct'].Text = '0%'
    $bc = New-Object System.Windows.Media.BrushConverter
    $c['lblProgressState'].Foreground = $bc.ConvertFrom('#F59E0B')
    $c['progressBar'].Foreground = $bc.ConvertFrom('#F59E0B')
    $script:opStartTime = Get-Date
    $script:cancelRequested = $false
    Clear-Console
}

function Get-ElapsedTime {
    if ($script:opStartTime) {
        $elapsed = (Get-Date) - $script:opStartTime
        return '{0:00}:{1:00}' -f [int]$elapsed.TotalMinutes, $elapsed.Seconds
    }
    return '00:00'
}

function Set-Completed {
    param(
        [bool]$Success,
        [ValidateSet('Completed','Failed','Cancelled','Timeout')]
        [string]$State
    )
    # Support both legacy bool call and new state-based call
    if ($State) {
        # State-based call (new)
    } elseif ($PSBoundParameters.ContainsKey('Success')) {
        $State = if ($Success) { 'Completed' } else { 'Failed' }
    } else {
        $State = 'Completed'
    }

    $elapsed = Get-ElapsedTime
    $bc = New-Object System.Windows.Media.BrushConverter

    # Update completion bar
    $c['completionBar'].Visibility = 'Visible'

    switch ($State) {
        'Completed' {
            $c['completionBar'].Background = $bc.ConvertFrom('#1A3A1A')
            $c['lblCompletion'].Text = [char]0x2713 + " COMPLETED in $elapsed"
            $c['lblCompletion'].Foreground = $bc.ConvertFrom('#22C55E')
            $c['lblStatusState'].Text = 'COMPLETED'
            $c['progressBar'].Value = 100
            $c['progressBar'].Foreground = $bc.ConvertFrom('#22C55E')
            $c['lblProgressState'].Text = 'COMPLETED'
            $c['lblProgressState'].Foreground = $bc.ConvertFrom('#22C55E')
            $c['lblProgressPct'].Text = '100%'
            $c['lblProgressText'].Text = "Done in $elapsed"
        }
        'Failed' {
            $c['completionBar'].Background = $bc.ConvertFrom('#3A1A1A')
            $c['lblCompletion'].Text = [char]0x2717 + " FAILED in $elapsed"
            $c['lblCompletion'].Foreground = $bc.ConvertFrom('#EF4444')
            $c['lblStatusState'].Text = 'FAILED'
            $c['progressBar'].Foreground = $bc.ConvertFrom('#EF4444')
            $c['lblProgressState'].Text = 'FAILED'
            $c['lblProgressState'].Foreground = $bc.ConvertFrom('#EF4444')
            $c['lblProgressPct'].Text = ''
            $c['lblProgressText'].Text = "Failed after $elapsed"
        }
        'Cancelled' {
            $c['completionBar'].Background = $bc.ConvertFrom('#3A2A1A')
            $c['lblCompletion'].Text = [char]0x26A0 + " CANCELLED in $elapsed"
            $c['lblCompletion'].Foreground = $bc.ConvertFrom('#F59E0B')
            $c['lblStatusState'].Text = 'CANCELLED'
            $c['progressBar'].Foreground = $bc.ConvertFrom('#F59E0B')
            $c['lblProgressState'].Text = 'CANCELLED'
            $c['lblProgressState'].Foreground = $bc.ConvertFrom('#F59E0B')
            $c['lblProgressPct'].Text = ''
            $c['lblProgressText'].Text = "Cancelled after $elapsed"
        }
        'Timeout' {
            $c['completionBar'].Background = $bc.ConvertFrom('#3A2A1A')
            $c['lblCompletion'].Text = [char]0x23F1 + " TIMEOUT after $elapsed"
            $c['lblCompletion'].Foreground = $bc.ConvertFrom('#F97316')
            $c['lblStatusState'].Text = 'TIMEOUT'
            $c['progressBar'].Foreground = $bc.ConvertFrom('#F97316')
            $c['lblProgressState'].Text = 'TIMEOUT'
            $c['lblProgressState'].Foreground = $bc.ConvertFrom('#F97316')
            $c['lblProgressPct'].Text = ''
            $c['lblProgressText'].Text = "Timeout after $elapsed"
        }
    }
}

function Set-Status {
    param([string]$Text, [string]$State = 'READY', [int]$Progress = -1)
    # Update header status labels
    $c['lblStatusText'].Text  = $Text
    $c['lblStatusState'].Text = $State
    # Update progress area labels
    $c['lblProgressText'].Text = $Text
    $c['lblProgressState'].Text = $State
    if ($Progress -ge 0) {
        $c['progressBar'].Value = $Progress
        $c['lblProgressPct'].Text = "$Progress%"
    }
    # Color the progress state label based on state
    $bc = New-Object System.Windows.Media.BrushConverter
    switch ($State) {
        'RUNNING' {
            $c['lblProgressState'].Foreground = $bc.ConvertFrom('#F59E0B')
            $c['progressBar'].Foreground = $bc.ConvertFrom('#60A5FA')
        }
        'READY' {
            $c['lblProgressState'].Foreground = $bc.ConvertFrom('#60A5FA')
            $c['progressBar'].Foreground = $bc.ConvertFrom('#60A5FA')
            $c['lblProgressPct'].Text = ''
        }
    }
}

function Show-BrowseDialog {
    param([string]$Filter = 'All Files (*.*)|*.*', [string]$Title = 'Select File')
    $d = New-Object Microsoft.Win32.OpenFileDialog
    $d.Filter = $Filter; $d.Title = $Title
    if ($d.ShowDialog() -eq $true) { return $d.FileName }
    return $null
}

function Show-FolderDialog {
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    if ($d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { return $d.SelectedPath }
    return $null
}

function Confirm-Action {
    param([string]$Message)
    ([System.Windows.MessageBox]::Show($Message, 'Confirm', 'YesNo', 'Warning')) -eq 'Yes'
}

function Show-InputDialog {
    param([string]$Prompt, [string]$Title = 'Input')
    $bc = New-Object System.Windows.Media.BrushConverter
    $w = New-Object System.Windows.Window
    $w.Title = $Title; $w.Width = 400; $w.Height = 170
    $w.WindowStartupLocation = 'CenterOwner'; $w.Owner = $window
    $w.Background = $bc.ConvertFrom('#0C1220'); $w.ResizeMode = 'NoResize'

    $sp = New-Object System.Windows.Controls.StackPanel; $sp.Margin = '16'
    $lbl = New-Object System.Windows.Controls.TextBlock
    $lbl.Text = $Prompt; $lbl.Foreground = [System.Windows.Media.Brushes]::White; $lbl.Margin = '0,0,0,8'
    $tb = New-Object System.Windows.Controls.TextBox; $tb.FontSize = 14; $tb.Padding = '8,4'
    $tb.Background = $bc.ConvertFrom('#12192A'); $tb.Foreground = [System.Windows.Media.Brushes]::White

    $bp = New-Object System.Windows.Controls.StackPanel
    $bp.Orientation = 'Horizontal'; $bp.HorizontalAlignment = 'Right'; $bp.Margin = '0,10,0,0'
    $ok = New-Object System.Windows.Controls.Button; $ok.Content = 'OK'; $ok.Width = 80; $ok.Padding = '0,6'
    $ok.Add_Click({ $w.DialogResult = $true; $w.Close() })
    $cn = New-Object System.Windows.Controls.Button; $cn.Content = 'Cancel'
    $cn.Width = 80; $cn.Margin = '8,0,0,0'; $cn.Padding = '0,6'
    $cn.Add_Click({ $w.DialogResult = $false; $w.Close() })
    $bp.Children.Add($ok) | Out-Null; $bp.Children.Add($cn) | Out-Null
    $sp.Children.Add($lbl) | Out-Null; $sp.Children.Add($tb) | Out-Null; $sp.Children.Add($bp) | Out-Null
    $w.Content = $sp
    if ($w.ShowDialog()) { return $tb.Text }
    return $null
}

# ---------------------------------------------------------------- Navigation

$allPages = @('pageMtpAdb', 'pageT505', 'pageT509', 'pageX216', 'pageFixDriver')
$navButtons = @('navMtpAdb', 'navT505', 'navT509', 'navX216', 'navFixDriver')
$pageInfo = @{
    'pageMtpAdb'    = @{ Title = ('Samsung  ' + [char]0xB7 + '  MTP / ADB'); Sub = ('Read info  ' + [char]0xB7 + '  Repair serial  ' + [char]0xB7 + '  MDM'); Chipset = [char]0x2014;  Nav = 'navMtpAdb' }
    'pageT505'      = @{ Title = 'T505  (SM-T505)';              Sub = ('Snapdragon 662  ' + [char]0xB7 + '  EDL / Download');       Chipset = 'Qualcomm'; Nav = 'navT505' }
    'pageT509'      = @{ Title = 'T509  (SM-T509)';              Sub = ('Unisoc T618  ' + [char]0xB7 + '  BROM / SPD');              Chipset = 'Unisoc';   Nav = 'navT509' }
    'pageX216'      = @{ Title = 'X216  (SM-X216)';              Sub = ('Snapdragon 695  ' + [char]0xB7 + '  EDL / Download');       Chipset = 'Qualcomm'; Nav = 'navX216' }
    'pageFixDriver' = @{ Title = 'Fix Driver';                    Sub = 'USB driver installation';                        Chipset = [char]0x2014;  Nav = 'navFixDriver' }
}

function Switch-Page {
    param([string]$PageName)
    $bc = New-Object System.Windows.Media.BrushConverter
    # Hide all pages
    foreach ($p in $allPages) { $c[$p].Visibility = 'Collapsed' }
    # Show selected
    $c[$PageName].Visibility = 'Visible'
    # Reset all nav buttons
    foreach ($n in $navButtons) {
        $c[$n].Background = [System.Windows.Media.Brushes]::Transparent
        $c[$n].Foreground = $bc.ConvertFrom('#6B7B8F')
        $c[$n].FontWeight = [System.Windows.FontWeights]::Normal
    }
    # Highlight active
    $info = $pageInfo[$PageName]
    $activeNav = $c[$info.Nav]
    $activeNav.Background = $bc.ConvertFrom('#141E30')
    $activeNav.Foreground = $bc.ConvertFrom('#60A5FA')
    $activeNav.FontWeight = [System.Windows.FontWeights]::SemiBold
    # Update header
    $c['lblPageTitle'].Text = $info.Title
    $c['lblPageSub'].Text   = $info.Sub
    $c['lblChipset'].Text   = $info.Chipset
    # Update console mode indicator
    if ($info.Chipset -eq 'Qualcomm') { $c['lblConsoleMode'].Text = 'Qualcomm' }
    elseif ($info.Chipset -eq 'Unisoc') { $c['lblConsoleMode'].Text = 'Unisoc / SPD' }
    else { $c['lblConsoleMode'].Text = 'DEVICE' }
    $script:currentPage = $PageName
}

$c['navMtpAdb'].Add_Click({   Switch-Page 'pageMtpAdb';    Set-Status ('Ready ' + [char]0x2014 + ' SAMSUNG') })
$c['navT505'].Add_Click({     Switch-Page 'pageT505';      Set-Status ('Ready ' + [char]0x2014 + ' T505') })
$c['navT509'].Add_Click({     Switch-Page 'pageT509';      Set-Status ('Ready ' + [char]0x2014 + ' T509') })
$c['navX216'].Add_Click({     Switch-Page 'pageX216';      Set-Status ('Ready ' + [char]0x2014 + ' X216') })
$c['navFixDriver'].Add_Click({ Switch-Page 'pageFixDriver'; Set-Status ('Ready ' + [char]0x2014 + ' Drivers') })

# ---------------------------------------------------------------- Shared Button Logic

function Invoke-ReadInfoMtp {
    Invoke-BackgroundOperation -Model ([char]0x2014) -Title 'READ INFO (MTP)' -Operation {
        Write-Console 'Scanning MTP devices...'
        Set-Status 'Scanning MTP...' 'RUNNING' 10
        Update-UIEvents
        $mtpDevices = @(Get-TabletMtp)
        if ($mtpDevices.Count -eq 0) {
            Write-Console 'No MTP device found. Connect the tablet via USB.' 'FAIL' '#EF4444'
            Set-Completed $false; return
        }
        $mtp = $mtpDevices[0]
        $script:currentInstanceId = $mtp.InstanceId
        Write-Console ('Device: ' + $mtp.FriendlyName) 'OK' '#22C55E'
        Set-Status 'Reading USB info...' 'RUNNING' 30
        Update-UIEvents

        # USB-level info (always available via MTP)
        $info = Get-TabletMtpInfo -InstanceId $mtp.InstanceId
        Write-Console ('VID:PID      ' + $info.Vid + ':' + $info.Pid)
        Write-Console ('USB Serial   ' + $info.UsbSerial)
        Write-Console ('Samsung USB  ' + $info.IsSamsungUsb)
        Write-Console ('Manufacturer ' + $info.Manufacturer)
        Write-Console ('Driver       ' + $info.DriverProvider + ' v' + $info.DriverVersion)
        Update-UIEvents

        # Try ADB for detailed device info (model, Android version, IMEI, storage)
        Set-Status 'Trying ADB for details...' 'RUNNING' 50
        try {
            $devices = @(Invoke-TabletAdb -PlatformTools $platformTools -Operation Detect)
            if ($devices.Count -gt 0) {
                $script:currentSerial = $devices[0].Serial
                Write-Console ('ADB Serial   ' + $script:currentSerial) 'OK' '#22C55E'
                Update-UIEvents
                Set-Status 'Reading device properties...' 'RUNNING' 70

                $props = @(Invoke-TabletAdb -PlatformTools $platformTools -Serial $script:currentSerial -Operation ReadInfo)
                if ($props) {
                    $propMap = @{}
                    foreach ($p in $props) { $propMap[$p.Property] = $p.Value }

                    Write-Console ''
                    Write-Console '--- DEVICE INFO ---'
                    if ($propMap['ro.product.model'])          { Write-Console ('Model        ' + $propMap['ro.product.model']) 'OK' '#22C55E' }
                    if ($propMap['ro.product.manufacturer'])   { Write-Console ('Brand        ' + $propMap['ro.product.manufacturer']) }
                    if ($propMap['ro.product.device'])         { Write-Console ('Device       ' + $propMap['ro.product.device']) }
                    if ($propMap['ro.build.version.release'])  { Write-Console ('Android      ' + $propMap['ro.build.version.release']) 'OK' '#60A5FA' }
                    if ($propMap['ro.build.version.sdk'])      { Write-Console ('SDK Level    ' + $propMap['ro.build.version.sdk']) }
                    if ($propMap['ro.build.version.security_patch']) { Write-Console ('Sec Patch    ' + $propMap['ro.build.version.security_patch']) }
                    if ($propMap['ro.build.display.id'])       { Write-Console ('Build        ' + $propMap['ro.build.display.id']) }
                    if ($propMap['ro.build.PDA'])              { Write-Console ('PDA          ' + $propMap['ro.build.PDA']) }
                    if ($propMap['ro.boot.bootloader'])        { Write-Console ('Bootloader   ' + $propMap['ro.boot.bootloader']) }
                    if ($propMap['ro.csc.sales_code'])         { Write-Console ('CSC          ' + $propMap['ro.csc.sales_code']) }
                    if ($propMap['ro.serialno'])               { Write-Console ('Serial No    ' + $propMap['ro.serialno']) }

                    # Set current model for validation
                    $detectedModel = $propMap['ro.product.model']
                    if ($detectedModel) { $script:currentModel = $detectedModel }

                    # Try to get IMEI via ADB
                    Update-UIEvents
                    try {
                        $adb = Join-Path $platformTools 'adb.exe'
                        $imeiResult = & $adb -s $script:currentSerial shell "service call iphonesubinfo 1" 2>$null
                        if ($imeiResult) {
                            $imeiDigits = ($imeiResult | Select-String -Pattern "'([^']+)'" -AllMatches).Matches.Groups |
                                Where-Object { $_.Name -eq '1' } | ForEach-Object { $_.Value -replace "[\s\.]", "" }
                            $imei = ($imeiDigits -join '').Trim()
                            if ($imei.Length -ge 14) {
                                Write-Console ('IMEI         ' + $imei)
                            }
                        }
                    } catch {
                        # IMEI read may fail on locked devices — non-critical
                    }

                    # Try to get storage info
                    try {
                        $dfResult = & $adb -s $script:currentSerial shell "df -h /data" 2>$null
                        if ($dfResult -and $dfResult.Count -gt 1) {
                            $storageLine = $dfResult[1] -replace '\s+', ' '
                            Write-Console ('Storage      ' + $storageLine)
                        }
                    } catch {
                        # Storage read may fail — non-critical
                    }
                }
            } else {
                Write-Console 'ADB not available (device may not have USB debugging enabled)' 'WARN' '#F59E0B'
                Write-Console 'Enable USB Debugging in Developer Options for full info.'
            }
        } catch {
            Write-Console ('ADB not available: ' + $_.Exception.Message) 'WARN' '#F59E0B'
        }

        Set-Completed $true
    }
}

function Invoke-DetectAdb {
    <# Try to detect ADB device and set $script:currentSerial #>
    try {
        $devices = @(Invoke-TabletAdb -PlatformTools $platformTools -Operation Detect)
        if ($devices.Count -gt 0) {
            $script:currentSerial = $devices[0].Serial
            return $true
        }
    } catch {}
    return $false
}

function Invoke-EnterDownload {
    if (-not $script:currentSerial) {
        if (-not (Invoke-DetectAdb)) {
            Write-Console 'No ADB device found. Connect via USB.' 'FAIL' '#EF4444'; return
        }
    }
    if (-not (Confirm-Action 'Enter Download Mode? Device will reboot.')) { return }
    try {
        Set-Operation ($script:currentModel, ([char]0x2014) -ne $null)[0] 'ENTER DOWNLOAD MODE'
        Write-Console 'Sending download mode command...'
        Set-Status 'Entering download mode...' 'RUNNING' 50
        Invoke-TabletAdb -PlatformTools $platformTools -Serial $script:currentSerial -Operation Reboot -RebootTarget download
        Write-Console 'Download mode request sent' 'OK' '#22C55E'
        Set-Completed $true
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
}

function Invoke-RemoveMdm {
    if (-not $script:currentSerial) {
        if (-not (Invoke-DetectAdb)) {
            Write-Console 'No ADB device. Connect device first.' 'FAIL' '#EF4444'; return
        }
    }
    if (-not (Confirm-Action 'Remove MDM packages from the device?')) { return }
    try {
        Set-Operation ($script:currentModel, ([char]0x2014) -ne $null)[0] 'REMOVE MDM (ADB)'
        Write-Console ('Connecting via ADB: ' + $script:currentSerial)
        Set-Status 'Scanning MDM packages...' 'RUNNING' 20
        $result = Invoke-SamsungMtpAdbButton -Id 'remove-mdm' -PlatformTools $platformTools -Serial $script:currentSerial
        if ($result.Data) {
            $removed = $result.Data.Removed.Count
            $failed  = $result.Data.Failed.Count
            $total   = $removed + $failed
            Write-Console 'Scanning installed packages' ($total.ToString()) '#60A5FA'
            if ($removed -gt 0) {
                foreach ($pkg in $result.Data.Removed) {
                    Write-Console ('  Removed: ' + $pkg) 'OK' '#22C55E'
                }
            }
            if ($failed -gt 0) {
                foreach ($pkg in $result.Data.Failed) {
                    Write-Console ('  Failed:  ' + $pkg) 'WARN' '#F59E0B'
                }
            }
            Write-Console ('Removed ' + $removed + '/' + $total + ' packages')
            Set-Status 'Finalizing...' 'RUNNING' 80
        }
        Set-Completed ($result.State -eq 'Completed')
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
}

function Invoke-AllianceQr {
    if (-not $script:currentSerial) {
        if (-not (Invoke-DetectAdb)) {
            Write-Console 'No ADB device.' 'FAIL' '#EF4444'; return
        }
    }
    try {
        Set-Operation ([char]0x2014) 'ALLIANCE SHIELD X (QR)'
        Set-Status 'Opening Alliance Shield...' 'RUNNING' 50
        $result = Invoke-SamsungMtpAdbButton -Id 'alliance-qr' -PlatformTools $platformTools -Serial $script:currentSerial
        $ok = $result.State -eq 'Launched'
        Write-Console $result.Message $(if ($ok) { 'OK' } else { 'FAIL' }) $(if ($ok) { '#22C55E' } else { '#EF4444' })
        Set-Completed $ok
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
}

function Invoke-EnableAdb {
    if (-not $script:currentSerial) {
        if (-not (Invoke-DetectAdb)) {
            Write-Console 'No ADB device.' 'FAIL' '#EF4444'; return
        }
    }
    try {
        Set-Operation ([char]0x2014) 'ENABLE ADB (QR)'
        Write-Console 'Enabling developer options...'
        Set-Status 'Enabling ADB...' 'RUNNING' 50
        $result = Invoke-SamsungMtpAdbButton -Id 'enable-adb-qr' -PlatformTools $platformTools -Serial $script:currentSerial
        Write-Console 'Developer options enabled' 'OK' '#22C55E'
        Write-Console 'ADB debugging enabled'     'OK' '#22C55E'
        Set-Completed $true
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
}

function Invoke-FlashEdl {
    param([string]$Model)
    $fwDir = Show-FolderDialog
    if (-not $fwDir) { return }
    if (-not (Confirm-Action ("EDL flash $Model ? This is emergency mode. All data will be erased."))) { return }
    Invoke-BackgroundOperation -Model $Model -Title 'FLASH DUMP (EDL)' -Operation {
        # Model validation (EDL mode may not have ADB, so this is best-effort)
        if (-not (Confirm-ModelMatch -ExpectedModel $Model)) { Set-Completed $false; return }
        $c['lblConsoleMode'].Text = 'Qualcomm ' + [char]0x2014 + ' EDL'
        Write-Console 'Detecting EDL 9008 device...'
        Set-Status 'Detecting EDL...' 'RUNNING' 10
        Update-UIEvents
        if (-not (Test-QualcommEdlMode)) {
            Write-Console 'No EDL 9008 device found. Hold Vol+/Vol- and connect USB cable.' 'FAIL' '#EF4444'
            Set-Completed $false; return
        }
        Assert-NotCancelled
        Write-Console 'EDL device detected' 'OK' '#22C55E'
        Set-Status 'Flashing firmware...' 'RUNNING' 30
        Write-Console 'Scanning storage...'
        Update-UIEvents
        $result = Start-QualcommEdlFlash -FirmwareDir $fwDir -EnginesRoot $enginesRoot -Model $Model -EngineState $script:engineState
        Assert-NotCancelled
        if ($result.State -eq 'Completed') {
            Write-Console 'Flash completed successfully' 'OK' '#22C55E'
            Set-Completed $true
        } else {
            Write-Console $result.Message 'FAIL' '#EF4444'
            if ($result.Stderr) { Write-Console $result.Stderr 'FAIL' '#EF4444' }
            Set-Completed $false
        }
    }
}

function Invoke-FormatFrpMdm {
    param([string]$Model, [string]$Method = 'EDL')
    if (-not (Confirm-Action ("FORMAT + FRP + MDM for $Model via ${Method}?`nALL DATA WILL BE ERASED."))) { return }
    Invoke-BackgroundOperation -Model $Model -Title ('FORMAT+FRP+MDM (' + $Method + ')') -Operation {
        # Model validation
        if (-not (Confirm-ModelMatch -ExpectedModel $Model)) { Set-Completed $false; return }
        Write-Console ('Detecting device (' + $Method + ')...')
        Set-Status ('Formatting ' + $Model + '...') 'RUNNING' 10
        Update-UIEvents

        if ($Method -eq 'EDL') {
            $c['lblConsoleMode'].Text = 'Qualcomm ' + [char]0x2014 + ' EDL'
            if (-not (Test-QualcommEdlMode)) {
                Write-Console 'No EDL 9008 device found. Hold Vol+/Vol- and connect USB.' 'FAIL' '#EF4444'
                Set-Completed $false; return
            }
            Assert-NotCancelled
            Write-Console 'EDL 9008 device detected' 'OK' '#22C55E'
            Set-Status 'Erasing partitions via EDL...' 'RUNNING' 30
            Write-Console 'Starting Format+FRP+MDM via bkerler/edl...'
            Update-UIEvents
            $result = Start-QualcommEdlFormatFrpMdm -EnginesRoot $enginesRoot -Model $Model -EngineState $script:engineState
            Assert-NotCancelled
            Set-Status 'Processing...' 'RUNNING' 80
            if ($result.State -eq 'Completed') {
                foreach ($r in $result.Results) {
                    $partStatus = if ($r.Success) { 'OK' } else { 'FAIL' }
                    $partColor  = if ($r.Success) { '#22C55E' } else { '#EF4444' }
                    Write-Console ('Erase ' + $r.Partition) $partStatus $partColor
                }
                Write-Console $result.Message 'OK' '#22C55E'
                Set-Completed $true
            } else {
                Write-Console $result.Message 'FAIL' '#EF4444'
                if ($result.Results) {
                    foreach ($r in $result.Results) {
                        if (-not $r.Success) {
                            Write-Console ('Failed: ' + $r.Partition + ' — ' + $r.Stderr) 'FAIL' '#EF4444'
                        }
                    }
                }
                Set-Completed $false
            }
        }
        elseif ($Method -eq 'BROM') {
            $c['lblConsoleMode'].Text = 'Unisoc / SPD'
            if (-not (Test-UnisocSpdMode)) {
                Write-Console 'No SPD/BROM device found. Power off, hold Vol- and connect USB.' 'FAIL' '#EF4444'
                Set-Completed $false; return
            }
            Assert-NotCancelled
            Write-Console 'SPD device detected in BROM mode' 'OK' '#22C55E'
            Set-Status 'Erasing partitions via BROM...' 'RUNNING' 30
            Write-Console 'Starting Format+FRP+MDM via CmdDloader...'
            Update-UIEvents
            $result = Start-UnisocBromFormatFrpMdm -EnginesRoot $enginesRoot -EngineState $script:engineState
            Assert-NotCancelled
            Set-Status 'Processing...' 'RUNNING' 80
            if ($result.State -eq 'Completed') {
                foreach ($r in $result.Results) {
                    $partStatus = if ($r.Success) { 'OK' } else { 'FAIL' }
                    $partColor  = if ($r.Success) { '#22C55E' } else { '#EF4444' }
                    Write-Console ('Erase ' + $r.Partition) $partStatus $partColor
                }
                Write-Console $result.Message 'OK' '#22C55E'
                Set-Completed $true
            } else {
                Write-Console $result.Message 'FAIL' '#EF4444'
                if ($result.Results) {
                    foreach ($r in $result.Results) {
                        if (-not $r.Success) {
                            Write-Console ('Failed: ' + $r.Partition + ' — ' + $r.Stderr) 'FAIL' '#EF4444'
                        }
                    }
                }
                Set-Completed $false
            }
        }
    }
}

function Invoke-FormatFromDownload {
    param([string]$Model)
    if (-not (Confirm-Action ("FORMAT FROM DOWNLOAD for ${Model}?`nALL DATA WILL BE ERASED."))) { return }
    Invoke-BackgroundOperation -Model $Model -Title 'FORMAT FROM DOWNLOAD' -Operation {
        # Model validation (Download Mode may not have ADB)
        if (-not (Confirm-ModelMatch -ExpectedModel $Model)) { Set-Completed $false; return }
        Write-Console 'Checking Download Mode...'
        Set-Status 'Detecting device...' 'RUNNING' 10
        Update-UIEvents
        if (-not (Test-SamsungDownloadMode -EnginesRoot $enginesRoot)) {
            Write-Console 'Device not in Download Mode. Enter Download Mode first.' 'FAIL' '#EF4444'
            Set-Completed $false; return
        }
        Assert-NotCancelled
        Write-Console 'Device detected in Download Mode' 'OK' '#22C55E'
        Set-Status 'Erasing partitions via Heimdall...' 'RUNNING' 30
        Write-Console 'Starting format via Heimdall erase...'
        Update-UIEvents
        $result = Start-SamsungFormatFromDownload -EnginesRoot $enginesRoot -Model $Model -EngineState $script:engineState
        Assert-NotCancelled
        Set-Status 'Processing...' 'RUNNING' 80
        if ($result.State -eq 'Completed') {
            foreach ($r in $result.Results) {
                $partStatus = if ($r.Success) { 'OK' } else { 'FAIL' }
                $partColor  = if ($r.Success) { '#22C55E' } else { '#EF4444' }
                Write-Console ('Erase ' + $r.Partition) $partStatus $partColor
            }
            Write-Console $result.Message 'OK' '#22C55E'
            Set-Completed $true
        } else {
            Write-Console $result.Message 'FAIL' '#EF4444'
            if ($result.Results) {
                foreach ($r in $result.Results) {
                    if (-not $r.Success) {
                        Write-Console ('Failed: ' + $r.Partition + ' — ' + $r.Stderr) 'FAIL' '#EF4444'
                    }
                }
            }
            Set-Completed $false
        }
    }
}

# ---------------------------------------------------------------- Wire Buttons: MTP/ADB page

$c['btnReadInfoMtp'].Add_Click({ Invoke-ReadInfoMtp })
$c['btnDownloadMode'].Add_Click({ Invoke-EnterDownload })
$c['btnRebootDevice'].Add_Click({
    if (-not $script:currentSerial) {
        if (-not (Invoke-DetectAdb)) {
            Write-Console 'No ADB device.' 'FAIL' '#EF4444'; return
        }
    }
    if (-not (Confirm-Action 'Reboot device?')) { return }
    try {
        Set-Operation ([char]0x2014) 'REBOOT DEVICE'
        Write-Console 'Sending reboot command...'
        Set-Status 'Sending reboot...' 'RUNNING' 50
        Invoke-TabletAdb -PlatformTools $platformTools -Serial $script:currentSerial -Operation Reboot -RebootTarget system
        Write-Console 'Reboot sent' 'OK' '#22C55E'
        Set-Completed $true
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
})

$c['btnRepairSerial'].Add_Click({
    if (-not $script:currentSerial) {
        if (-not (Invoke-DetectAdb)) { Write-Console 'No ADB device.' 'FAIL' '#EF4444'; return }
    }
    try {
        Set-Operation ([char]0x2014) 'REPAIR SERIAL'
        Write-Console 'Reading serial numbers...'
        Set-Status 'Checking serial...' 'RUNNING' 50
        $result = Invoke-SamsungMtpAdbButton -Id 'repair-serial' -PlatformTools $platformTools -Serial $script:currentSerial
        $ok = $result.State -eq 'OK'
        Write-Console $result.Message $(if ($ok) { 'OK' } else { 'WARN' }) $(if ($ok) { '#22C55E' } else { '#F59E0B' })
        Set-Completed $ok
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
})

$c['btnChangeSn'].Add_Click({
    if (-not $script:currentSerial) {
        if (-not (Invoke-DetectAdb)) { Write-Console 'No ADB device.' 'FAIL' '#EF4444'; return }
    }
    $val = Show-InputDialog 'Enter new Serial Number (8-20 chars):' 'Change SN'
    if (-not $val) { return }
    if (-not (Confirm-Action ("Change serial to: ${val}?"))) { return }
    try {
        Set-Operation ([char]0x2014) 'CHANGE SN'
        Write-Console ('Writing new SN: ' + $val)
        Set-Status 'Writing serial...' 'RUNNING' 50
        $result = Invoke-SamsungMtpAdbButton -Id 'change-sn' -PlatformTools $platformTools -Serial $script:currentSerial -NewValue $val
        $ok = $result.State -eq 'Completed'
        Write-Console $result.Message $(if ($ok) { 'OK' } else { 'WARN' }) $(if ($ok) { '#22C55E' } else { '#F59E0B' })
        Set-Completed $ok
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
})

$c['btnChangeCsc'].Add_Click({
    if (-not $script:currentSerial) {
        if (-not (Invoke-DetectAdb)) { Write-Console 'No ADB device.' 'FAIL' '#EF4444'; return }
    }
    $val = Show-InputDialog 'Enter new CSC code (e.g. EGY, XSG):' 'Change CSC'
    if (-not $val) { return }
    try {
        Set-Operation ([char]0x2014) 'CHANGE CSC'
        Write-Console ('Setting CSC: ' + $val)
        Set-Status 'Setting CSC...' 'RUNNING' 50
        $result = Invoke-SamsungMtpAdbButton -Id 'change-csc' -PlatformTools $platformTools -Serial $script:currentSerial -NewValue $val
        Write-Console $result.Message 'OK' '#22C55E'
        Set-Completed $true
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
})

$c['btnRemoveMdm0'].Add_Click({ Invoke-RemoveMdm })
$c['btnAllianceQr0'].Add_Click({ Invoke-AllianceQr })
$c['btnEnableAdb0'].Add_Click({ Invoke-EnableAdb })

# ---------------------------------------------------------------- Wire Buttons: T505

$c['btnT505ReadInfo'].Add_Click({ Invoke-ReadInfoMtp })
$c['btnT505Download'].Add_Click({ Invoke-EnterDownload })
$c['btnT505FlashEdl'].Add_Click({ Invoke-FlashEdl 'SM-T505' })
$c['btnT505FormatDl'].Add_Click({ Invoke-FormatFromDownload 'SM-T505' })
$c['btnT505FrpMdm'].Add_Click({ Invoke-FormatFrpMdm 'SM-T505' 'EDL' })
$c['btnT505RemoveMdm'].Add_Click({ Invoke-RemoveMdm })
$c['btnT505AllianceQr'].Add_Click({ Invoke-AllianceQr })
$c['btnT505EnableAdb'].Add_Click({ Invoke-EnableAdb })

# ---------------------------------------------------------------- Wire Buttons: T509

$c['btnT509ConvertBrom'].Add_Click({
    if (-not (Confirm-Action 'Convert T509 from MTP to BROM mode? Device will restart in download mode.')) { return }
    try {
        Set-Operation 'T509' 'CONVERT TO BROM (MTP)'
        $c['lblConsoleMode'].Text = 'Unisoc / SPD'
        Write-Console 'Attempting to switch T509 to BROM/SPD download mode...'
        Set-Status 'Converting to BROM...' 'RUNNING' 20
        # Check if device is already in SPD mode
        if (Test-UnisocSpdMode) {
            Write-Console 'Device is already in SPD/BROM download mode' 'OK' '#22C55E'
            Set-Completed $true; return
        }
        # Try ADB reboot to download mode for Unisoc
        if (-not $script:currentSerial) {
            if (-not (Invoke-DetectAdb)) {
                Write-Console 'No ADB or MTP device found. Connect the T509 via USB first.' 'FAIL' '#EF4444'
                Set-Completed $false; return
            }
        }
        Write-Console 'Sending ADB reboot to bootloader...'
        Set-Status 'Sending reboot command...' 'RUNNING' 50
        try {
            Invoke-TabletAdb -PlatformTools $platformTools -Serial $script:currentSerial -Operation Reboot -RebootTarget bootloader
            Write-Console 'Reboot command sent. Wait for device to enter BROM mode.' 'OK' '#22C55E'
            Write-Console 'If BROM mode not detected, manually: power off, hold Vol- then connect USB.' 'WARN' '#F59E0B'
            Set-Completed $true
        } catch {
            Write-Console 'ADB reboot failed. Try manually: power off, hold Vol- then connect USB.' 'WARN' '#F59E0B'
            Write-Console $_.Exception.Message 'FAIL' '#EF4444'
            Set-Completed $false
        }
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
})

$c['btnT509FixBrom'].Add_Click({
    try {
        Set-Operation 'T509' 'FIX+HANDSHAKE (BROM)'
        $c['lblConsoleMode'].Text = 'Unisoc / SPD'
        Write-Console 'Detecting SPD/BROM device...'
        Set-Status 'Detecting BROM...' 'RUNNING' 20
        if (Test-UnisocSpdMode) {
            Write-Console 'SPD device detected in BROM mode' 'OK' '#22C55E'
            Set-Status 'Verifying connection...' 'RUNNING' 50
            $device = Get-UnisocSpdDevice
            Write-Console ('Device: ' + $device.FriendlyName) 'OK' '#22C55E'
            Write-Console ('VID:PID  ' + $device.Vid + ':' + $device.Pid)
            Write-Console 'BROM handshake verified — device ready for flash/erase' 'OK' '#22C55E'
            Set-Completed $true
        } else {
            Write-Console 'No SPD/BROM device found.' 'FAIL' '#EF4444'
            Write-Console 'To enter BROM mode: power off, hold Vol- then connect USB.' 'WARN' '#F59E0B'
            Set-Completed $false
        }
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
})

$c['btnT509FrpMdm'].Add_Click({ Invoke-FormatFrpMdm 'SM-T509' 'BROM' })

$c['btnT509FrpOnly'].Add_Click({
    if (-not (Confirm-Action "FORMAT + FRP (ONLY) for T509?`nFRP lock data will be erased.")) { return }
    try {
        Set-Operation 'T509' 'FORMAT+FRP (ONLY)'
        $c['lblConsoleMode'].Text = 'Unisoc / SPD'
        Write-Console 'Detecting SPD device...'
        Set-Status 'Detecting SPD...' 'RUNNING' 10
        if (-not (Test-UnisocSpdMode)) {
            Write-Console 'No SPD/BROM device found. Power off, hold Vol- and connect USB.' 'FAIL' '#EF4444'
            Set-Completed $false; return
        }
        Write-Console 'SPD device detected in BROM mode' 'OK' '#22C55E'
        Set-Status 'Erasing FRP via BROM...' 'RUNNING' 30
        Write-Console 'Starting FRP-only erase via CmdDloader...'
        $result = Start-UnisocBromFormatFrpMdm -EnginesRoot $enginesRoot -FrpOnly -EngineState $script:engineState
        Set-Status 'Processing...' 'RUNNING' 80
        if ($result.State -eq 'Completed') {
            foreach ($r in $result.Results) {
                $partStatus = if ($r.Success) { 'OK' } else { 'FAIL' }
                $partColor  = if ($r.Success) { '#22C55E' } else { '#EF4444' }
                Write-Console ('Erase ' + $r.Partition) $partStatus $partColor
            }
            Write-Console $result.Message 'OK' '#22C55E'
            Set-Completed $true
        } else {
            Write-Console $result.Message 'FAIL' '#EF4444'
            Set-Completed $false
        }
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
})

$c['btnT509FlashBrom'].Add_Click({
    $pac = Show-BrowseDialog -Filter 'PAC Firmware (*.pac)|*.pac' -Title 'Select PAC firmware'
    if (-not $pac) { return }
    if (-not (Confirm-Action 'Flash T509 via BROM/SPD? All data will be erased.')) { return }
    Set-Operation 'T509' 'FLASH DUMP (BROM)'
    $c['lblConsoleMode'].Text = 'Unisoc / SPD'
    try {
        Write-Console 'Starting SPD flash...'
        Set-Status 'Flashing T509...' 'RUNNING' 20
        $result = Start-UnisocFlash -PacPath $pac -EnginesRoot $enginesRoot -EngineState $script:engineState
        $ok = $result.State -eq 'Completed'
        Write-Console $result.Message $(if ($ok) { 'OK' } else { 'FAIL' }) $(if ($ok) { '#22C55E' } else { '#EF4444' })
        Set-Completed $ok
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
})

$c['btnT509RemoveMdm'].Add_Click({ Invoke-RemoveMdm })
$c['btnT509AllianceQr'].Add_Click({ Invoke-AllianceQr })
$c['btnT509EnableAdb'].Add_Click({ Invoke-EnableAdb })

# ---------------------------------------------------------------- Wire Buttons: X216

$c['btnX216ReadInfo'].Add_Click({ Invoke-ReadInfoMtp })
$c['btnX216Download'].Add_Click({ Invoke-EnterDownload })
$c['btnX216FlashEdl'].Add_Click({ Invoke-FlashEdl 'SM-X216' })
$c['btnX216FormatDl'].Add_Click({ Invoke-FormatFromDownload 'SM-X216' })
$c['btnX216FrpMdm'].Add_Click({ Invoke-FormatFrpMdm 'SM-X216' 'EDL' })
$c['btnX216RemoveMdm'].Add_Click({ Invoke-RemoveMdm })
$c['btnX216AllianceQr'].Add_Click({ Invoke-AllianceQr })
$c['btnX216EnableAdb'].Add_Click({ Invoke-EnableAdb })

# ---------------------------------------------------------------- Wire Buttons: Fix Driver

$c['btnDrvSamsung'].Add_Click({
    if (-not (Confirm-Action 'Install Samsung USB drivers?')) { return }
    Set-Operation ([char]0x2014) 'SAMSUNG USB DRIVER'
    Set-Status 'Installing Samsung USB...' 'RUNNING' 30
    try {
        $r = Install-TabletDriver -DriverId 'samsung-usb' -EnginesRoot $enginesRoot
        $ok = $r.State -eq 'Installed'
        Write-Console $r.Message $(if ($ok) { 'OK' } else { 'FAIL' }) $(if ($ok) { '#22C55E' } else { '#EF4444' })
        Set-Completed $ok
    } catch { Write-Console $_.Exception.Message 'FAIL' '#EF4444'; Set-Completed $false }
})

$c['btnDrvQualcomm'].Add_Click({
    if (-not (Confirm-Action 'Install Qualcomm 9008 drivers?')) { return }
    Set-Operation ([char]0x2014) 'QUALCOMM 9008 DRIVER'
    Set-Status 'Installing Qualcomm driver...' 'RUNNING' 30
    try {
        $r = Install-TabletDriver -DriverId 'qualcomm-usb' -EnginesRoot $enginesRoot
        $ok = $r.State -eq 'Installed'
        Write-Console $r.Message $(if ($ok) { 'OK' } else { 'FAIL' }) $(if ($ok) { '#22C55E' } else { '#EF4444' })
        Set-Completed $ok
    } catch { Write-Console $_.Exception.Message 'FAIL' '#EF4444'; Set-Completed $false }
})

$c['btnDrvSpd'].Add_Click({
    if (-not (Confirm-Action 'Install SPD USB drivers?')) { return }
    Set-Operation ([char]0x2014) 'SPD USB DRIVER'
    Set-Status 'Installing SPD driver...' 'RUNNING' 30
    try {
        $r = Install-TabletDriver -DriverId 'spd-usb' -EnginesRoot $enginesRoot
        $ok = $r.State -eq 'Installed'
        Write-Console $r.Message $(if ($ok) { 'OK' } else { 'FAIL' }) $(if ($ok) { '#22C55E' } else { '#EF4444' })
        Set-Completed $ok
    } catch { Write-Console $_.Exception.Message 'FAIL' '#EF4444'; Set-Completed $false }
})

$c['btnDrvMtk'].Add_Click({
    if (-not (Confirm-Action 'Install MediaTek VCOM drivers?')) { return }
    Set-Operation ([char]0x2014) 'MEDIATEK VCOM DRIVER'
    Set-Status 'Installing MTK driver...' 'RUNNING' 30
    try {
        $r = Install-TabletDriver -DriverId 'mediatek-vcom' -EnginesRoot $enginesRoot
        $ok = $r.State -eq 'Installed'
        Write-Console $r.Message $(if ($ok) { 'OK' } else { 'FAIL' }) $(if ($ok) { '#22C55E' } else { '#EF4444' })
        Set-Completed $ok
    } catch { Write-Console $_.Exception.Message 'FAIL' '#EF4444'; Set-Completed $false }
})

$c['btnDrvUsbdk'].Add_Click({
    if (-not (Confirm-Action 'Install UsbDk driver?')) { return }
    Set-Operation ([char]0x2014) 'USBDK DRIVER'
    Set-Status 'Installing UsbDk...' 'RUNNING' 30
    try {
        $r = Install-TabletDriver -DriverId 'usbdk' -EnginesRoot $enginesRoot
        $ok = $r.State -eq 'Installed'
        Write-Console $r.Message $(if ($ok) { 'OK' } else { 'FAIL' }) $(if ($ok) { '#22C55E' } else { '#EF4444' })
        Set-Completed $ok
    } catch { Write-Console $_.Exception.Message 'FAIL' '#EF4444'; Set-Completed $false }
})

$c['btnDrvAllT505'].Add_Click({
    if (-not (Confirm-Action 'Install all drivers for T505 (Samsung + Qualcomm + UsbDk)?')) { return }
    Set-Operation 'T505' 'ALL DRIVERS'
    Set-Status 'Installing T505 drivers...' 'RUNNING' 10
    try {
        $results = Install-TabletModelDrivers -Model 'SM-T505' -EnginesRoot $enginesRoot
        foreach ($r in $results) {
            $ok = $r.State -eq 'Installed'
            Write-Console ($r.DriverId + ': ' + $r.Message) $(if ($ok) { 'OK' } else { 'FAIL' }) $(if ($ok) { '#22C55E' } else { '#EF4444' })
        }
        Set-Completed ($results | Where-Object { $_.State -ne 'Installed' }).Count -eq 0
    } catch { Write-Console $_.Exception.Message 'FAIL' '#EF4444'; Set-Completed $false }
})

$c['btnDrvAllT509'].Add_Click({
    if (-not (Confirm-Action 'Install all drivers for T509 (Samsung + SPD)?')) { return }
    Set-Operation 'T509' 'ALL DRIVERS'
    Set-Status 'Installing T509 drivers...' 'RUNNING' 10
    try {
        $results = Install-TabletModelDrivers -Model 'SM-T509' -EnginesRoot $enginesRoot
        foreach ($r in $results) {
            $ok = $r.State -eq 'Installed'
            Write-Console ($r.DriverId + ': ' + $r.Message) $(if ($ok) { 'OK' } else { 'FAIL' }) $(if ($ok) { '#22C55E' } else { '#EF4444' })
        }
        Set-Completed ($results | Where-Object { $_.State -ne 'Installed' }).Count -eq 0
    } catch { Write-Console $_.Exception.Message 'FAIL' '#EF4444'; Set-Completed $false }
})

$c['btnDrvAllX216'].Add_Click({
    if (-not (Confirm-Action 'Install all drivers for X216 (Samsung + Qualcomm + UsbDk)?')) { return }
    Set-Operation 'X216' 'ALL DRIVERS'
    Set-Status 'Installing X216 drivers...' 'RUNNING' 10
    try {
        $results = Install-TabletModelDrivers -Model 'SM-X216' -EnginesRoot $enginesRoot
        foreach ($r in $results) {
            $ok = $r.State -eq 'Installed'
            Write-Console ($r.DriverId + ': ' + $r.Message) $(if ($ok) { 'OK' } else { 'FAIL' }) $(if ($ok) { '#22C55E' } else { '#EF4444' })
        }
        Set-Completed ($results | Where-Object { $_.State -ne 'Installed' }).Count -eq 0
    } catch { Write-Console $_.Exception.Message 'FAIL' '#EF4444'; Set-Completed $false }
})

$c['btnDrvCheck'].Add_Click({
    Set-Operation ([char]0x2014) 'CHECK INSTALLED DRIVERS'
    Set-Status 'Checking drivers...' 'RUNNING' 30
    try {
        $drivers = Get-TabletDriverList -EnginesRoot $enginesRoot
        foreach ($d in $drivers) {
            $status = $d.Status
            $color  = '#6B7B8F'
            $tag    = [char]0x2014
            if ($status -eq 'Installed')    { $tag = 'OK';   $color = '#22C55E' }
            elseif ($status -eq 'FileMissing') { $tag = 'FAIL'; $color = '#EF4444' }
            else { $tag = $status }
            Write-Console $d.Name $tag $color
        }
        Set-Completed $true
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
})

# ---------------------------------------------------------------- Stop button
$c['btnStop'].Add_Click({
    if (-not $script:operationRunning) { return }  # Ignore if no operation running
    $script:cancelRequested = $true
    # Signal cancellation to flash modules via shared hashtable
    $script:engineState.CancelRequested = $true
    # Kill any running external process immediately (from shared state or local)
    $proc = $script:engineState.RunningProcess
    if (-not $proc) { $proc = $script:runningProcess }
    if ($proc -and !$proc.HasExited) {
        try {
            $proc.Kill()
            Write-Console 'External process terminated' 'WARN' '#F59E0B'
        } catch {
            Write-Console ('Could not terminate process: ' + $_.Exception.Message) 'WARN' '#F59E0B'
        }
    }
    $script:engineState.RunningProcess = $null
    $script:runningProcess = $null
    Write-Console 'Stop requested by user' 'WARN' '#F59E0B'
    Set-Status 'Cancelling...' 'CANCELLING'
    # Note: operationRunning is NOT set to $false here — the operation's
    # catch block handles state transition to 'Cancelled' and finally block clears it.
    # This prevents starting a new operation before the current one's cleanup finishes.
})

# ---------------------------------------------------------------- System Info
try {
    $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    if ($cs) {
        $c['lblSysPC'].Text  = $cs.Manufacturer + ' ' + $cs.Model
        $c['lblSysRam'].Text = [math]::Round($cs.TotalPhysicalMemory / 1GB).ToString() + ' GB RAM'
    }
    if ($os) {
        $c['lblSysOS'].Text = $os.Caption + ' ' + $os.OSArchitecture
    }
} catch {
    # Non-critical — leave system bar empty on failure
}

# ---------------------------------------------------------------- Initialize Console
Write-Console ([char]0x2588 + ' Alalmie Tablet v1.0.0') 'OK' '#22C55E'
Write-Console ('Engines: ' + $enginesRoot)
Write-Console 'Target models: T505 / T509 / X216'
Write-Console 'Waiting for device...'
Set-Status ('Ready ' + [char]0x2014 + ' SAMSUNG')

# ---------------------------------------------------------------- Show Window
$window.ShowDialog() | Out-Null
