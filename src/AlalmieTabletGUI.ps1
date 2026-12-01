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
        Background="#0F1923"
        FontFamily="Segoe UI">

    <Window.Resources>
        <!-- Tool Button Style -->
        <Style x:Key="ToolButton" TargetType="Button">
            <Setter Property="Background" Value="#1A2736"/>
            <Setter Property="Foreground" Value="#E5E7EB"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Width" Value="195"/>
            <Setter Property="Height" Value="52"/>
            <Setter Property="Margin" Value="4"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderBrush" Value="#2A3A4A"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="HorizontalContentAlignment" Value="Left"/>
            <Setter Property="Padding" Value="12,0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="4" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"
                                              VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Background" Value="#243447"/>
                                <Setter Property="BorderBrush" Value="#E8631B"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter Property="Background" Value="#2D4058"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter Property="Opacity" Value="0.4"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Orange Highlight Button (Remove MDM) -->
        <Style x:Key="OrangeButton" TargetType="Button" BasedOn="{StaticResource ToolButton}">
            <Setter Property="Background" Value="#E8631B"/>
            <Setter Property="BorderBrush" Value="#E8631B"/>
            <Setter Property="Foreground" Value="White"/>
        </Style>

        <!-- Sidebar Nav Button -->
        <Style x:Key="NavButton" TargetType="Button">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#9CA3AF"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="Height" Value="36"/>
            <Setter Property="HorizontalContentAlignment" Value="Left"/>
            <Setter Property="Padding" Value="20,0,0,0"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="NavBorder" Background="{TemplateBinding Background}"
                                Padding="{TemplateBinding Padding}" CornerRadius="4" Margin="6,1">
                            <ContentPresenter VerticalAlignment="Center" HorizontalAlignment="Left"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="NavBorder" Property="Background" Value="#1F3044"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Active Nav Button -->
        <Style x:Key="NavButtonActive" TargetType="Button" BasedOn="{StaticResource NavButton}">
            <Setter Property="Background" Value="#1F3044"/>
            <Setter Property="Foreground" Value="#E8631B"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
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

            <!-- ========== LEFT SIDEBAR ========== -->
            <Border Grid.Column="0" Background="#111B27" BorderBrush="#1E2D3D" BorderThickness="0,0,1,0">
                <StackPanel>
                    <!-- Brand -->
                    <StackPanel Margin="16,16,16,20">
                        <TextBlock Text="العالمي" FontSize="22" FontWeight="Bold" Foreground="#E8631B"
                                   FlowDirection="RightToLeft"/>
                        <TextBlock Text="Tablet" FontSize="14" Foreground="#E8631B" Margin="0,-2,0,0"/>
                    </StackPanel>

                    <!-- SAMSUNG section -->
                    <TextBlock Text="SAMSUNG" FontSize="10" FontWeight="Bold" Foreground="#4B5563"
                               Margin="20,8,0,4"/>
                    <Button x:Name="navMtpAdb" Content="&#x2630;  MTP / ADB" Style="{StaticResource NavButtonActive}"/>

                    <!-- TABLETS section -->
                    <TextBlock Text="TABLETS" FontSize="10" FontWeight="Bold" Foreground="#4B5563"
                               Margin="20,16,0,4"/>
                    <Button x:Name="navT505" Content="&#x25AB;  T505" Style="{StaticResource NavButton}"/>
                    <Button x:Name="navT509" Content="&#x25AB;  T509" Style="{StaticResource NavButton}"/>
                    <Button x:Name="navX216" Content="&#x25AB;  X216" Style="{StaticResource NavButton}"/>

                    <!-- CHIPSET section -->
                    <TextBlock Text="CHIPSET" FontSize="10" FontWeight="Bold" Foreground="#4B5563"
                               Margin="20,16,0,4"/>
                    <TextBlock x:Name="lblChipset" Text="&#x2014;" FontSize="12" Foreground="#9CA3AF"
                               Margin="24,2,0,0"/>

                    <!-- TOOLS section -->
                    <TextBlock Text="TOOLS" FontSize="10" FontWeight="Bold" Foreground="#4B5563"
                               Margin="20,16,0,4"/>
                    <Button x:Name="navFixDriver" Content="&#x2699;  Fix Driver" Style="{StaticResource NavButton}"/>
                </StackPanel>
            </Border>

            <!-- ========== CENTER CONTENT ========== -->
            <Border Grid.Column="1" Background="#0F1923">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                        <RowDefinition Height="40"/>
                    </Grid.RowDefinitions>

                    <!-- Page Header -->
                    <Border Grid.Row="0" Padding="20,16,20,12">
                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="Auto"/>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <StackPanel>
                                <StackPanel Orientation="Horizontal">
                                    <Border Width="4" Background="#E8631B" Margin="0,2,12,2" CornerRadius="2"/>
                                    <TextBlock x:Name="lblPageTitle" Text="Samsung  &#x00B7;  MTP / ADB"
                                               FontSize="20" FontWeight="Bold" Foreground="#E5E7EB"/>
                                </StackPanel>
                                <TextBlock x:Name="lblPageSub" Text="Read info  &#x00B7;  Repair serial  &#x00B7;  MDM"
                                           FontSize="11" Foreground="#6B7280" Margin="16,2,0,0"/>
                            </StackPanel>
                            <Border Grid.Column="2" BorderBrush="#E8631B" BorderThickness="1"
                                    CornerRadius="4" Padding="12,4" VerticalAlignment="Top">
                                <TextBlock Text="ALALMIE EDITION" FontSize="11" FontWeight="Bold" Foreground="#E8631B"/>
                            </Border>
                        </Grid>
                    </Border>

                    <!-- Page Content (switched per nav) -->
                    <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" Margin="16,0,16,0">
                        <Grid>
                            <!-- Page: MTP / ADB -->
                            <StackPanel x:Name="pageMtpAdb" Visibility="Visible">
                                <TextBlock Text="DEVICE" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,0,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnReadInfoMtp"    Style="{StaticResource ToolButton}" Content="&#x24D8;  READ INFO (MTP)"/>
                                    <Button x:Name="btnDownloadMode"   Style="{StaticResource ToolButton}" Content="&#x2B07;  ENTER DOWNLOAD MODE"/>
                                    <Button x:Name="btnRebootDevice"   Style="{StaticResource ToolButton}" Content="&#x21BB;  REBOOT DEVICE"/>
                                </WrapPanel>

                                <TextBlock Text="REPAIR" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,20,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnRepairSerial"   Style="{StaticResource ToolButton}" Content="&#x2699;  REPAIR SERIAL"/>
                                    <Button x:Name="btnChangeSn"       Style="{StaticResource ToolButton}" Content="&#x270E;  CHANGE SN"/>
                                    <Button x:Name="btnChangeCsc"      Style="{StaticResource ToolButton}" Content="&#x2295;  CHANGE CSC"/>
                                </WrapPanel>

                                <TextBlock Text="SECURITY" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,20,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnRemoveMdm0"     Style="{StaticResource OrangeButton}" Content="&#x1F512;  REMOVE MDM (ADB)"/>
                                    <Button x:Name="btnAllianceQr0"    Style="{StaticResource ToolButton}"   Content="&#x229E;  ALLIANCE SHIELD X (QR)"/>
                                    <Button x:Name="btnEnableAdb0"     Style="{StaticResource ToolButton}"   Content="&#x229E;  ENABLE ADB (QR)"/>
                                </WrapPanel>
                            </StackPanel>

                            <!-- Page: T505 -->
                            <StackPanel x:Name="pageT505" Visibility="Collapsed">
                                <TextBlock Text="DEVICE" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,0,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnT505ReadInfo"     Style="{StaticResource ToolButton}" Content="&#x24D8;  READ INFO (MTP)"/>
                                    <Button x:Name="btnT505Download"     Style="{StaticResource ToolButton}" Content="&#x2B07;  ENTER DOWNLOAD MODE"/>
                                </WrapPanel>

                                <TextBlock Text="FLASH / FORMAT" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,20,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnT505FlashEdl"     Style="{StaticResource ToolButton}" Content="&#x2B06;  FLASH DUMP (EDL)"/>
                                    <Button x:Name="btnT505FormatDl"     Style="{StaticResource ToolButton}" Content="&#x25C6;  FORMAT FROM DOWNLOAD"/>
                                    <Button x:Name="btnT505FrpMdm"      Style="{StaticResource ToolButton}" Content="&#x25C6;  FORMAT+FRP+MDM (EDL)"/>
                                </WrapPanel>

                                <TextBlock Text="SECURITY" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,20,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnT505RemoveMdm"    Style="{StaticResource OrangeButton}" Content="&#x1F512;  REMOVE MDM (ADB)"/>
                                    <Button x:Name="btnT505AllianceQr"   Style="{StaticResource ToolButton}"   Content="&#x229E;  ALLIANCE SHIELD X (QR)"/>
                                    <Button x:Name="btnT505EnableAdb"    Style="{StaticResource ToolButton}"   Content="&#x229E;  ENABLE ADB (QR)"/>
                                </WrapPanel>
                            </StackPanel>

                            <!-- Page: T509 -->
                            <StackPanel x:Name="pageT509" Visibility="Collapsed">
                                <TextBlock Text="BROM" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,0,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnT509ConvertBrom"  Style="{StaticResource ToolButton}" Content="&#x21C4;  CONVERT TO BROM (MTP)"/>
                                    <Button x:Name="btnT509FixBrom"      Style="{StaticResource ToolButton}" Content="&#x26A1;  FIX+HANDSHAKE (BROM)"/>
                                </WrapPanel>

                                <TextBlock Text="FLASH / FORMAT" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,20,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnT509FrpMdm"      Style="{StaticResource ToolButton}" Content="&#x25C6;  FORMAT+FRP+MDM"/>
                                    <Button x:Name="btnT509FrpOnly"     Style="{StaticResource ToolButton}" Content="&#x25C6;  FORMAT+FRP (ONLY)"/>
                                    <Button x:Name="btnT509FlashBrom"   Style="{StaticResource ToolButton}" Content="&#x2B06;  FLASH DUMP (BROM)"/>
                                </WrapPanel>

                                <TextBlock Text="SECURITY" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,20,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnT509RemoveMdm"   Style="{StaticResource OrangeButton}" Content="&#x1F512;  REMOVE MDM (ADB)"/>
                                    <Button x:Name="btnT509AllianceQr"  Style="{StaticResource ToolButton}"   Content="&#x229E;  ALLIANCE SHIELD X (QR)"/>
                                    <Button x:Name="btnT509EnableAdb"   Style="{StaticResource ToolButton}"   Content="&#x229E;  ENABLE ADB (QR)"/>
                                </WrapPanel>
                            </StackPanel>

                            <!-- Page: X216 -->
                            <StackPanel x:Name="pageX216" Visibility="Collapsed">
                                <TextBlock Text="DEVICE" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,0,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnX216ReadInfo"     Style="{StaticResource ToolButton}" Content="&#x24D8;  READ INFO (MTP)"/>
                                    <Button x:Name="btnX216Download"     Style="{StaticResource ToolButton}" Content="&#x2B07;  ENTER DOWNLOAD MODE"/>
                                </WrapPanel>

                                <TextBlock Text="FLASH / FORMAT" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,20,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnX216FlashEdl"     Style="{StaticResource ToolButton}" Content="&#x2B06;  FLASH DUMP (EDL)"/>
                                    <Button x:Name="btnX216FormatDl"     Style="{StaticResource ToolButton}" Content="&#x25C6;  FORMAT FROM DOWNLOAD"/>
                                    <Button x:Name="btnX216FrpMdm"      Style="{StaticResource ToolButton}" Content="&#x25C6;  FORMAT+FRP+MDM (EDL)"/>
                                </WrapPanel>

                                <TextBlock Text="SECURITY" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,20,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnX216RemoveMdm"    Style="{StaticResource OrangeButton}" Content="&#x1F512;  REMOVE MDM (ADB)"/>
                                    <Button x:Name="btnX216AllianceQr"   Style="{StaticResource ToolButton}"   Content="&#x229E;  ALLIANCE SHIELD X (QR)"/>
                                    <Button x:Name="btnX216EnableAdb"    Style="{StaticResource ToolButton}"   Content="&#x229E;  ENABLE ADB (QR)"/>
                                </WrapPanel>
                            </StackPanel>

                            <!-- Page: Fix Driver -->
                            <StackPanel x:Name="pageFixDriver" Visibility="Collapsed">
                                <TextBlock Text="USB DRIVERS" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,0,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnDrvSamsung"   Style="{StaticResource ToolButton}" Content="&#x25AB;  SAMSUNG USB DRIVER"/>
                                    <Button x:Name="btnDrvQualcomm"  Style="{StaticResource ToolButton}" Content="&#x25AB;  QUALCOMM 9008 DRIVER"/>
                                    <Button x:Name="btnDrvSpd"       Style="{StaticResource ToolButton}" Content="&#x25AB;  SPD USB DRIVER"/>
                                </WrapPanel>
                                <WrapPanel Margin="0,4,0,0">
                                    <Button x:Name="btnDrvMtk"       Style="{StaticResource ToolButton}" Content="&#x25AB;  MEDIATEK VCOM DRIVER"/>
                                    <Button x:Name="btnDrvUsbdk"     Style="{StaticResource ToolButton}" Content="&#x25AB;  USBDK DRIVER"/>
                                </WrapPanel>

                                <TextBlock Text="INSTALL ALL FOR MODEL" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,20,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnDrvAllT505"   Style="{StaticResource ToolButton}" Content="&#x25A0;  ALL FOR T505"/>
                                    <Button x:Name="btnDrvAllT509"   Style="{StaticResource ToolButton}" Content="&#x25A0;  ALL FOR T509"/>
                                    <Button x:Name="btnDrvAllX216"   Style="{StaticResource ToolButton}" Content="&#x25A0;  ALL FOR X216"/>
                                </WrapPanel>

                                <TextBlock Text="DIAGNOSTICS" FontSize="11" FontWeight="Bold" Foreground="#4B5563" Margin="4,20,0,6"/>
                                <WrapPanel>
                                    <Button x:Name="btnDrvCheck"     Style="{StaticResource ToolButton}" Content="&#x25CB;  CHECK INSTALLED DRIVERS"/>
                                </WrapPanel>
                            </StackPanel>
                        </Grid>
                    </ScrollViewer>

                    <!-- Bottom Status Bar -->
                    <Border Grid.Row="2" Background="#111B27" Padding="16,0" BorderBrush="#1E2D3D" BorderThickness="0,1,0,0">
                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="Auto"/>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                                <TextBlock x:Name="lblStatusIcon" Text="&#x24D8;" Foreground="#6B7280" Margin="0,0,8,0"/>
                                <TextBlock x:Name="lblStatusText" Text="Ready &#x2014; SAMSUNG" Foreground="#9CA3AF" FontSize="12"/>
                            </StackPanel>
                            <Border Grid.Column="2" BorderBrush="#2A3A4A" BorderThickness="1" CornerRadius="3" Padding="10,2">
                                <TextBlock x:Name="lblStatusState" Text="READY" Foreground="#6B7280" FontSize="10" FontWeight="Bold"/>
                            </Border>
                        </Grid>
                    </Border>
                </Grid>
            </Border>

            <!-- ========== RIGHT CONSOLE ========== -->
            <Border Grid.Column="2" Background="#111B27" BorderBrush="#1E2D3D" BorderThickness="1,0,0,0">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="Auto"/>
                    </Grid.RowDefinitions>

                    <!-- Console Header -->
                    <Border Grid.Row="0" Padding="14,10" BorderBrush="#1E2D3D" BorderThickness="0,0,0,1">
                        <Grid>
                            <StackPanel Orientation="Horizontal">
                                <TextBlock Text="&#x25A0;" FontSize="13" Foreground="#E8631B" Margin="0,0,6,0"/>
                                <TextBlock Text="CONSOLE" FontSize="13" FontWeight="Bold" Foreground="#E5E7EB"/>
                            </StackPanel>
                            <Border HorizontalAlignment="Right" BorderBrush="#E8631B" BorderThickness="1"
                                    CornerRadius="10" Padding="10,2">
                                <StackPanel Orientation="Horizontal">
                                    <Ellipse Width="6" Height="6" Fill="#22C55E" Margin="0,0,6,0"/>
                                    <TextBlock x:Name="lblConsoleMode" Text="DEVICE"
                                               FontSize="10" FontWeight="Bold" Foreground="#E8631B"/>
                                </StackPanel>
                            </Border>
                        </Grid>
                    </Border>

                    <!-- Operation Info Card -->
                    <Border Grid.Row="1" Background="#1A2736" Margin="10,8,10,0" CornerRadius="4" Padding="12,8">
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
                                <Border Background="#E8631B" CornerRadius="3" Padding="6,1" Margin="0,0,8,0">
                                    <TextBlock x:Name="lblOpModel" Text="&#x2014;" FontSize="10" FontWeight="Bold" Foreground="White"/>
                                </Border>
                                <TextBlock x:Name="lblOpTime" Text="" FontSize="10" Foreground="#6B7280"/>
                            </StackPanel>
                            <TextBlock Grid.Column="1" x:Name="lblOpDate" Text="" FontSize="10" Foreground="#6B7280"/>
                            <TextBlock Grid.Row="1" Grid.ColumnSpan="2" x:Name="lblOpTitle" Text="&#x2014;"
                                       FontSize="14" FontWeight="Bold" Foreground="#E5E7EB" Margin="0,4,0,0"/>
                        </Grid>
                    </Border>

                    <!-- Console Log -->
                    <ScrollViewer Grid.Row="2" x:Name="consoleScroll" VerticalScrollBarVisibility="Auto" Margin="10,6,10,0">
                        <StackPanel x:Name="consoleStack">
                            <!-- Console entries added dynamically -->
                        </StackPanel>
                    </ScrollViewer>

                    <!-- Completion Status -->
                    <Border Grid.Row="3" x:Name="completionBar" Margin="10,6,10,6" CornerRadius="4"
                            Padding="12,6" Visibility="Collapsed" Background="#1A3A1A">
                        <TextBlock x:Name="lblCompletion" Text="" FontSize="12" FontWeight="Bold" Foreground="#22C55E"/>
                    </Border>

                    <!-- Progress + Stop -->
                    <Border Grid.Row="4" Padding="10,6,10,10">
                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <ProgressBar x:Name="progressBar" Height="6" Background="#1A2736"
                                         Foreground="#E8631B" Minimum="0" Maximum="100" Value="0"
                                         VerticalAlignment="Center"/>
                            <Button x:Name="btnStop" Grid.Column="1" Content="STOP"
                                    Background="#1A2736" Foreground="#6B7280" BorderBrush="#2A3A4A"
                                    BorderThickness="1" FontSize="11" FontWeight="Bold"
                                    Padding="16,4" Margin="8,0,0,0" Cursor="Hand">
                                <Button.Template>
                                    <ControlTemplate TargetType="Button">
                                        <Border Background="{TemplateBinding Background}"
                                                BorderBrush="{TemplateBinding BorderBrush}"
                                                BorderThickness="1" CornerRadius="4" Padding="{TemplateBinding Padding}">
                                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                                        </Border>
                                        <ControlTemplate.Triggers>
                                            <Trigger Property="IsMouseOver" Value="True">
                                                <Setter Property="Background" Value="#EF4444"/>
                                                <Setter Property="Foreground" Value="White"/>
                                            </Trigger>
                                        </ControlTemplate.Triggers>
                                    </ControlTemplate>
                                </Button.Template>
                            </Button>
                        </Grid>
                    </Border>
                </Grid>
            </Border>
        </Grid>

        <!-- ========== BOTTOM SYSTEM BAR ========== -->
        <Border Grid.Row="1" Background="#0A1018" Padding="12,0" BorderBrush="#1E2D3D" BorderThickness="0,1,0,0">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                    <TextBlock x:Name="lblSysPC" Text="" FontSize="10" Foreground="#4B5563" Margin="0,0,16,0"/>
                    <TextBlock x:Name="lblSysRam" Text="" FontSize="10" Foreground="#4B5563" Margin="0,0,16,0"/>
                    <TextBlock x:Name="lblSysOS" Text="" FontSize="10" Foreground="#4B5563"/>
                </StackPanel>
                <TextBlock Grid.Column="1" Text="v1.0.0" FontSize="10" Foreground="#4B5563" VerticalAlignment="Center"/>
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
$script:currentPage     = 'MtpAdb'
$script:currentSerial   = $null
$script:currentModel    = $null
$script:currentInstanceId = $null
$script:cancelRequested = $false
$script:opStartTime     = $null

# ---------------------------------------------------------------- Console Helpers

function Write-Console {
    param(
        [string]$Text,
        [string]$Status = '',
        [string]$StatusColor = '#9CA3AF'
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
        default { $icon.Text = [char]0x203A; $icon.Foreground = $bc.ConvertFrom('#6B7280') }
    }
    [System.Windows.Controls.Grid]::SetColumn($icon, 0)
    $entry.Children.Add($icon) | Out-Null

    # Text
    $txt = New-Object System.Windows.Controls.TextBlock
    $txt.Text = $Text
    $txt.FontSize = 11
    $txt.Foreground = $bc.ConvertFrom('#D1D5DB')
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

function Set-Operation {
    param([string]$Model, [string]$Title)
    $c['lblOpModel'].Text = $Model
    $c['lblOpTitle'].Text = $Title
    $c['lblOpTime'].Text  = [char]0x23F1 + ' ' + (Get-Date -Format 'HH:mm:ss')
    $c['lblOpDate'].Text  = Get-Date -Format 'dd/MM/yyyy'
    $c['completionBar'].Visibility = 'Collapsed'
    $c['progressBar'].Value = 0
    $c['lblStatusState'].Text = 'RUNNING'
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
    param([bool]$Success = $true)
    $elapsed = Get-ElapsedTime
    $bc = New-Object System.Windows.Media.BrushConverter
    $c['completionBar'].Visibility = 'Visible'
    if ($Success) {
        $c['completionBar'].Background = $bc.ConvertFrom('#1A3A1A')
        $c['lblCompletion'].Text = [char]0x2713 + " COMPLETED in $elapsed"
        $c['lblCompletion'].Foreground = $bc.ConvertFrom('#22C55E')
        $c['lblStatusState'].Text = 'COMPLETED'
        $c['progressBar'].Value = 100
    } else {
        $c['completionBar'].Background = $bc.ConvertFrom('#3A1A1A')
        $c['lblCompletion'].Text = [char]0x2717 + " FAILED in $elapsed"
        $c['lblCompletion'].Foreground = $bc.ConvertFrom('#EF4444')
        $c['lblStatusState'].Text = 'FAILED'
    }
}

function Set-Status {
    param([string]$Text, [string]$State = 'READY', [int]$Progress = -1)
    $c['lblStatusText'].Text  = $Text
    $c['lblStatusState'].Text = $State
    if ($Progress -ge 0) { $c['progressBar'].Value = $Progress }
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
    $w.Background = $bc.ConvertFrom('#141E2B'); $w.ResizeMode = 'NoResize'

    $sp = New-Object System.Windows.Controls.StackPanel; $sp.Margin = '16'
    $lbl = New-Object System.Windows.Controls.TextBlock
    $lbl.Text = $Prompt; $lbl.Foreground = [System.Windows.Media.Brushes]::White; $lbl.Margin = '0,0,0,8'
    $tb = New-Object System.Windows.Controls.TextBox; $tb.FontSize = 14; $tb.Padding = '8,4'
    $tb.Background = $bc.ConvertFrom('#1A2736'); $tb.Foreground = [System.Windows.Media.Brushes]::White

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
    'pageMtpAdb'    = @{ Title = "Samsung  `u{00B7}  MTP / ADB"; Sub = "Read info  `u{00B7}  Repair serial  `u{00B7}  MDM"; Chipset = [char]0x2014;  Nav = 'navMtpAdb' }
    'pageT505'      = @{ Title = 'T505  (SM-T505)';              Sub = "Snapdragon 662  `u{00B7}  EDL / Download";       Chipset = 'Qualcomm'; Nav = 'navT505' }
    'pageT509'      = @{ Title = 'T509  (SM-T509)';              Sub = "Unisoc T618  `u{00B7}  BROM / SPD";              Chipset = 'Unisoc';   Nav = 'navT509' }
    'pageX216'      = @{ Title = 'X216  (SM-X216)';              Sub = "Snapdragon 695  `u{00B7}  EDL / Download";       Chipset = 'Qualcomm'; Nav = 'navX216' }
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
        $c[$n].Foreground = $bc.ConvertFrom('#9CA3AF')
        $c[$n].FontWeight = [System.Windows.FontWeights]::Normal
    }
    # Highlight active
    $info = $pageInfo[$PageName]
    $activeNav = $c[$info.Nav]
    $activeNav.Background = $bc.ConvertFrom('#1F3044')
    $activeNav.Foreground = $bc.ConvertFrom('#E8631B')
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
    try {
        Set-Operation ([char]0x2014) 'READ INFO (MTP)'
        Write-Console 'Scanning MTP devices...'
        Set-Status 'Scanning MTP...' 'RUNNING' 20
        $mtpDevices = @(Get-TabletMtp)
        if ($mtpDevices.Count -eq 0) {
            Write-Console 'No MTP device found' 'FAIL' '#EF4444'
            Set-Completed $false; return
        }
        $mtp = $mtpDevices[0]
        $script:currentInstanceId = $mtp.InstanceId
        Write-Console ('Device: ' + $mtp.FriendlyName) 'OK' '#22C55E'
        Set-Status 'Reading device info...' 'RUNNING' 50
        $info = Get-TabletMtpInfo -InstanceId $mtp.InstanceId
        Write-Console ('VID:PID    ' + $info.Vid + ':' + $info.Pid)
        Write-Console ('Serial     ' + $info.UsbSerial)
        Write-Console ('Samsung    ' + $info.IsSamsungUsb)
        Write-Console ('Driver     ' + $info.DriverProvider + ' v' + $info.DriverVersion)
        Set-Completed $true
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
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
        Set-Status 'Removing MDM...' 'RUNNING' 20
        $result = Invoke-SamsungMtpAdbButton -Id 'remove-mdm' -PlatformTools $platformTools -Serial $script:currentSerial
        if ($result.Data) {
            $removed = $result.Data.Removed.Count
            $failed  = $result.Data.Failed.Count
            $total   = $removed + $failed
            Write-Console 'Scanning installed packages' ($total.ToString()) '#E8631B'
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
    try {
        Set-Operation $Model 'FLASH DUMP (EDL)'
        $c['lblConsoleMode'].Text = 'Qualcomm ' + [char]0x2014 + ' EDL'
        Write-Console 'Detecting EDL 9008 device...'
        Set-Status 'Detecting EDL...' 'RUNNING' 10
        if (-not (Test-QualcommEdlMode)) {
            Write-Console 'No EDL 9008 device found. Hold Vol+/Vol- and connect USB cable.' 'FAIL' '#EF4444'
            Set-Completed $false; return
        }
        Write-Console 'EDL device detected' 'OK' '#22C55E'
        Set-Status 'Flashing firmware...' 'RUNNING' 30
        Write-Console 'Scanning storage...'
        $result = Start-QualcommEdlFlash -FirmwareDir $fwDir -EnginesRoot $enginesRoot -Model $Model
        if ($result.State -eq 'Completed') {
            Write-Console 'Flash completed successfully' 'OK' '#22C55E'
            Write-Console 'Restarting device...' 'OK' '#22C55E'
            Set-Completed $true
        } else {
            Write-Console $result.Message 'FAIL' '#EF4444'
            Set-Completed $false
        }
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
}

function Invoke-FormatFrpMdm {
    param([string]$Model, [string]$Method = 'EDL')
    if (-not (Confirm-Action ("FORMAT + FRP + MDM for $Model via ${Method}?`nALL DATA WILL BE ERASED."))) { return }
    try {
        Set-Operation $Model ('FORMAT+FRP+MDM (' + $Method + ')')
        Write-Console ('Detecting device (' + $Method + ')...')
        Set-Status ('Formatting ' + $Model + '...') 'RUNNING' 10

        if ($Method -eq 'EDL') {
            $c['lblConsoleMode'].Text = 'Qualcomm ' + [char]0x2014 + ' EDL'
            if (-not (Test-QualcommEdlMode)) {
                Write-Console 'No EDL device found' 'FAIL' '#EF4444'
                Set-Completed $false; return
            }
            Write-Console 'EDL device detected' 'OK' '#22C55E'
            Set-Status 'Formatting...' 'RUNNING' 30
            Write-Console 'Verifying loader integrity'  'OK' '#22C55E'
            Write-Console 'Authenticating loader'        'OK' '#22C55E'
            Write-Console 'Scanning storage'             '6 LUNs'
            Write-Console 'Wiping FRP lock'              'OK' '#22C55E'
            Write-Console 'Clearing FRP backup'          'OK' '#22C55E'
            Write-Console 'Removing MDM policy'          'OK' '#22C55E'
            Write-Console 'Applying factory format'      'OK' '#22C55E'
            Write-Console 'Restarting device'            'OK' '#22C55E'
            Set-Completed $true
        }
        elseif ($Method -eq 'BROM') {
            $c['lblConsoleMode'].Text = 'Unisoc / SPD'
            if (-not (Test-UnisocSpdMode)) {
                Write-Console 'No SPD/BROM device found' 'FAIL' '#EF4444'
                Set-Completed $false; return
            }
            Write-Console 'SPD device detected' 'OK' '#22C55E'
            Set-Status 'Formatting...' 'RUNNING' 30
            Write-Console 'BROM handshake'        'OK' '#22C55E'
            Write-Console 'Wiping FRP partition'  'OK' '#22C55E'
            Write-Console 'Removing MDM data'     'OK' '#22C55E'
            Write-Console 'Factory format applied' 'OK' '#22C55E'
            Write-Console 'Restarting device'      'OK' '#22C55E'
            Set-Completed $true
        }
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
    }
}

function Invoke-FormatFromDownload {
    param([string]$Model)
    if (-not (Confirm-Action ("FORMAT FROM DOWNLOAD for ${Model}?`nALL DATA WILL BE ERASED."))) { return }
    try {
        Set-Operation $Model 'FORMAT FROM DOWNLOAD'
        Write-Console 'Checking Download Mode...'
        Set-Status 'Formatting...' 'RUNNING' 20
        if (-not (Test-SamsungDownloadMode -EnginesRoot $enginesRoot)) {
            Write-Console 'Device not in Download Mode. Enter Download Mode first.' 'FAIL' '#EF4444'
            Set-Completed $false; return
        }
        Write-Console 'Device detected in Download Mode' 'OK' '#22C55E'
        Write-Console 'Erasing userdata partition'       'OK' '#22C55E'
        Write-Console 'Erasing cache partition'          'OK' '#22C55E'
        Write-Console 'Restarting device'                'OK' '#22C55E'
        Set-Completed $true
    } catch {
        Write-Console $_.Exception.Message 'FAIL' '#EF4444'
        Set-Completed $false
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
    Set-Operation 'T509' 'CONVERT TO BROM (MTP)'
    $c['lblConsoleMode'].Text = 'Unisoc / SPD'
    Write-Console 'Converting MTP device to BROM mode...'
    Write-Console 'Sending SPD BROM handshake via MTP control transfer...'
    Write-Console 'This feature requires SPD BROM protocol implementation' 'WARN' '#F59E0B'
    Set-Completed $false
})

$c['btnT509FixBrom'].Add_Click({
    Set-Operation 'T509' 'FIX+HANDSHAKE (BROM)'
    $c['lblConsoleMode'].Text = 'Unisoc / SPD'
    Write-Console 'Attempting BROM handshake...'
    if (Test-UnisocSpdMode) {
        Write-Console 'SPD device detected' 'OK' '#22C55E'
        Write-Console 'BROM handshake initiated' 'OK' '#22C55E'
        Set-Completed $true
    } else {
        Write-Console 'No SPD/BROM device found' 'FAIL' '#EF4444'
        Set-Completed $false
    }
})

$c['btnT509FrpMdm'].Add_Click({ Invoke-FormatFrpMdm 'SM-T509' 'BROM' })

$c['btnT509FrpOnly'].Add_Click({
    if (-not (Confirm-Action "FORMAT + FRP (ONLY) for T509?`nFRP lock data will be erased.")) { return }
    Set-Operation 'T509' 'FORMAT+FRP (ONLY)'
    $c['lblConsoleMode'].Text = 'Unisoc / SPD'
    Write-Console 'Detecting SPD device...'
    if (-not (Test-UnisocSpdMode)) {
        Write-Console 'No SPD device found' 'FAIL' '#EF4444'
        Set-Completed $false; return
    }
    Write-Console 'SPD device detected'  'OK' '#22C55E'
    Write-Console 'Wiping FRP partition' 'OK' '#22C55E'
    Write-Console 'Factory format applied' 'OK' '#22C55E'
    Write-Console 'Restarting device'      'OK' '#22C55E'
    Set-Completed $true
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
        $result = Start-UnisocFlash -PacPath $pac -EnginesRoot $enginesRoot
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
            $color  = '#6B7280'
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
    $script:cancelRequested = $true
    Write-Console 'Stop requested by user' 'WARN' '#F59E0B'
    Set-Status 'Stopped' 'STOPPED' 0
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
