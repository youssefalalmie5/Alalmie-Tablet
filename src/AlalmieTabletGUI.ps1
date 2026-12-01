<#
.SYNOPSIS
    العالمي تابلت — Alalmie Tablet Maintenance Tool GUI
.DESCRIPTION
    WPF-based graphical interface for Samsung tablet maintenance.
    Supports: SM-T505, SM-T509, SM-X216
    Features: Device detection, flashing, driver installation, repair tools.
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
        Width="900" Height="700"
        MinWidth="800" MinHeight="600"
        WindowStartupLocation="CenterScreen"
        Background="#1E1E2E"
        Foreground="White"
        FontFamily="Segoe UI">

    <Window.Resources>
        <!-- Button Style -->
        <Style x:Key="ActionButton" TargetType="Button">
            <Setter Property="Background" Value="#3B82F6"/>
            <Setter Property="Foreground" Value="White"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Padding" Value="16,10"/>
            <Setter Property="Margin" Value="4"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border Background="{TemplateBinding Background}"
                                CornerRadius="6"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Background" Value="#2563EB"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter Property="Background" Value="#1D4ED8"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter Property="Background" Value="#4B5563"/>
                                <Setter Property="Foreground" Value="#9CA3AF"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="DangerButton" TargetType="Button" BasedOn="{StaticResource ActionButton}">
            <Setter Property="Background" Value="#EF4444"/>
            <Style.Triggers>
                <Trigger Property="IsMouseOver" Value="True">
                    <Setter Property="Background" Value="#DC2626"/>
                </Trigger>
            </Style.Triggers>
        </Style>

        <Style x:Key="SuccessButton" TargetType="Button" BasedOn="{StaticResource ActionButton}">
            <Setter Property="Background" Value="#22C55E"/>
            <Style.Triggers>
                <Trigger Property="IsMouseOver" Value="True">
                    <Setter Property="Background" Value="#16A34A"/>
                </Trigger>
            </Style.Triggers>
        </Style>

        <Style x:Key="WarningButton" TargetType="Button" BasedOn="{StaticResource ActionButton}">
            <Setter Property="Background" Value="#F59E0B"/>
            <Setter Property="Foreground" Value="#1E1E2E"/>
            <Style.Triggers>
                <Trigger Property="IsMouseOver" Value="True">
                    <Setter Property="Background" Value="#D97706"/>
                </Trigger>
            </Style.Triggers>
        </Style>

        <!-- GroupBox Style -->
        <Style TargetType="GroupBox">
            <Setter Property="Foreground" Value="White"/>
            <Setter Property="BorderBrush" Value="#374151"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Margin" Value="4"/>
            <Setter Property="Padding" Value="8"/>
            <Setter Property="FontSize" Value="13"/>
        </Style>

        <!-- TabItem Style -->
        <Style TargetType="TabItem">
            <Setter Property="Foreground" Value="#9CA3AF"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="Padding" Value="14,8"/>
            <Style.Triggers>
                <Trigger Property="IsSelected" Value="True">
                    <Setter Property="Foreground" Value="White"/>
                </Trigger>
            </Style.Triggers>
        </Style>
    </Window.Resources>

    <Grid>
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="160"/>
        </Grid.RowDefinitions>

        <!-- Header -->
        <Border Grid.Row="0" Background="#111827" Padding="16,12">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                    <TextBlock Text="العالمي تابلت" FontSize="22" FontWeight="Bold" Foreground="#3B82F6"/>
                    <TextBlock Text="Alalmie Tablet Maintenance Tool" FontSize="12" Foreground="#6B7280" Margin="0,2,0,0"/>
                </StackPanel>
                <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
                    <Button x:Name="btnDetect" Content="🔍 Detect Device" Style="{StaticResource SuccessButton}" Width="140"/>
                    <Button x:Name="btnStop" Content="⛔ Stop" Style="{StaticResource DangerButton}" Width="80" IsEnabled="False"/>
                </StackPanel>
            </Grid>
        </Border>

        <!-- Device Info Bar -->
        <Border Grid.Row="1" Background="#1F2937" Padding="12,8">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>
                <StackPanel Grid.Column="0">
                    <TextBlock Text="Device" FontSize="10" Foreground="#6B7280"/>
                    <TextBlock x:Name="lblDevice" Text="Not Connected" FontSize="13" Foreground="#F59E0B"/>
                </StackPanel>
                <StackPanel Grid.Column="1">
                    <TextBlock Text="Model" FontSize="10" Foreground="#6B7280"/>
                    <TextBlock x:Name="lblModel" Text="—" FontSize="13"/>
                </StackPanel>
                <StackPanel Grid.Column="2">
                    <TextBlock Text="Serial" FontSize="10" Foreground="#6B7280"/>
                    <TextBlock x:Name="lblSerial" Text="—" FontSize="13"/>
                </StackPanel>
                <StackPanel Grid.Column="3">
                    <TextBlock Text="Connection" FontSize="10" Foreground="#6B7280"/>
                    <TextBlock x:Name="lblConnection" Text="—" FontSize="13"/>
                </StackPanel>
            </Grid>
        </Border>

        <!-- Main Tabs -->
        <TabControl Grid.Row="2" Background="#1E1E2E" BorderThickness="0" Margin="8,8,8,4">

            <!-- Tab 1: Device / MTP / ADB -->
            <TabItem Header="📱 Device">
                <ScrollViewer VerticalScrollBarVisibility="Auto" Margin="4">
                    <StackPanel>
                        <GroupBox Header="🔌 Device Operations">
                            <WrapPanel>
                                <Button x:Name="btnReadInfo" Content="📋 Read Info (MTP)" Style="{StaticResource ActionButton}"/>
                                <Button x:Name="btnReadAdb" Content="📋 Read Info (ADB)" Style="{StaticResource ActionButton}"/>
                                <Button x:Name="btnScanUsb" Content="🔎 Scan USB / COM" Style="{StaticResource ActionButton}"/>
                                <Button x:Name="btnReboot" Content="🔄 Reboot Device" Style="{StaticResource WarningButton}"/>
                                <Button x:Name="btnDownloadMode" Content="⬇️ Enter Download Mode" Style="{StaticResource WarningButton}"/>
                                <Button x:Name="btnRecoveryMode" Content="🛠️ Enter Recovery Mode" Style="{StaticResource WarningButton}"/>
                            </WrapPanel>
                        </GroupBox>

                        <GroupBox Header="🔧 Repair">
                            <WrapPanel>
                                <Button x:Name="btnRepairSerial" Content="🔢 Repair Serial" Style="{StaticResource ActionButton}"/>
                                <Button x:Name="btnChangeSn" Content="✏️ Change SN" Style="{StaticResource ActionButton}"/>
                                <Button x:Name="btnChangeCsc" Content="🌍 Change CSC" Style="{StaticResource ActionButton}"/>
                                <Button x:Name="btnFactoryReset" Content="🗑️ Factory Reset" Style="{StaticResource DangerButton}"/>
                            </WrapPanel>
                        </GroupBox>

                        <GroupBox Header="🔒 Security">
                            <WrapPanel>
                                <Button x:Name="btnRemoveMdm" Content="🚫 Remove MDM" Style="{StaticResource DangerButton}"/>
                                <Button x:Name="btnAllianceQr" Content="🛡️ Alliance Shield X" Style="{StaticResource ActionButton}"/>
                                <Button x:Name="btnEnableAdb" Content="🐛 Enable ADB" Style="{StaticResource ActionButton}"/>
                            </WrapPanel>
                        </GroupBox>
                    </StackPanel>
                </ScrollViewer>
            </TabItem>

            <!-- Tab 2: Flash (Samsung / Heimdall) -->
            <TabItem Header="⚡ Flash Samsung">
                <ScrollViewer VerticalScrollBarVisibility="Auto" Margin="4">
                    <StackPanel>
                        <GroupBox Header="📦 Samsung Firmware Flash (Heimdall) — T505 / X216">
                            <StackPanel>
                                <TextBlock Text="Select firmware files (tar.md5):" Margin="0,0,0,6" Foreground="#D1D5DB"/>
                                <Grid>
                                    <Grid.ColumnDefinitions>
                                        <ColumnDefinition Width="60"/>
                                        <ColumnDefinition Width="*"/>
                                        <ColumnDefinition Width="80"/>
                                    </Grid.ColumnDefinitions>
                                    <Grid.RowDefinitions>
                                        <RowDefinition Height="Auto"/>
                                        <RowDefinition Height="Auto"/>
                                        <RowDefinition Height="Auto"/>
                                        <RowDefinition Height="Auto"/>
                                    </Grid.RowDefinitions>

                                    <TextBlock Text="BL:" Grid.Row="0" VerticalAlignment="Center" Margin="0,2"/>
                                    <TextBox x:Name="txtBL" Grid.Row="0" Grid.Column="1" Margin="4,2" Background="#374151" Foreground="White" BorderBrush="#4B5563" Padding="6,4"/>
                                    <Button x:Name="btnBrowseBL" Content="Browse" Grid.Row="0" Grid.Column="2" Style="{StaticResource ActionButton}" Padding="8,4" Margin="2"/>

                                    <TextBlock Text="AP:" Grid.Row="1" VerticalAlignment="Center" Margin="0,2"/>
                                    <TextBox x:Name="txtAP" Grid.Row="1" Grid.Column="1" Margin="4,2" Background="#374151" Foreground="White" BorderBrush="#4B5563" Padding="6,4"/>
                                    <Button x:Name="btnBrowseAP" Content="Browse" Grid.Row="1" Grid.Column="2" Style="{StaticResource ActionButton}" Padding="8,4" Margin="2"/>

                                    <TextBlock Text="CP:" Grid.Row="2" VerticalAlignment="Center" Margin="0,2"/>
                                    <TextBox x:Name="txtCP" Grid.Row="2" Grid.Column="1" Margin="4,2" Background="#374151" Foreground="White" BorderBrush="#4B5563" Padding="6,4"/>
                                    <Button x:Name="btnBrowseCP" Content="Browse" Grid.Row="2" Grid.Column="2" Style="{StaticResource ActionButton}" Padding="8,4" Margin="2"/>

                                    <TextBlock Text="CSC:" Grid.Row="3" VerticalAlignment="Center" Margin="0,2"/>
                                    <TextBox x:Name="txtCSC" Grid.Row="3" Grid.Column="1" Margin="4,2" Background="#374151" Foreground="White" BorderBrush="#4B5563" Padding="6,4"/>
                                    <Button x:Name="btnBrowseCSC" Content="Browse" Grid.Row="3" Grid.Column="2" Style="{StaticResource ActionButton}" Padding="8,4" Margin="2"/>
                                </Grid>

                                <StackPanel Orientation="Horizontal" Margin="0,12,0,0">
                                    <ComboBox x:Name="cmbFlashModel" Width="140" Margin="0,0,8,0" Background="#374151" Foreground="White" FontSize="13">
                                        <ComboBoxItem Content="SM-T505" IsSelected="True"/>
                                        <ComboBoxItem Content="SM-X216"/>
                                    </ComboBox>
                                    <Button x:Name="btnStartFlash" Content="⚡ Start Flash" Style="{StaticResource DangerButton}" Width="140"/>
                                </StackPanel>
                            </StackPanel>
                        </GroupBox>
                    </StackPanel>
                </ScrollViewer>
            </TabItem>

            <!-- Tab 3: Flash (Qualcomm EDL) -->
            <TabItem Header="🔥 EDL 9008">
                <ScrollViewer VerticalScrollBarVisibility="Auto" Margin="4">
                    <StackPanel>
                        <GroupBox Header="🆘 Qualcomm EDL 9008 Emergency Flash — T505 / X216">
                            <StackPanel>
                                <TextBlock TextWrapping="Wrap" Foreground="#F87171" Margin="0,0,0,8"
                                    Text="⚠️ Emergency mode only! Use when device is completely bricked and won't enter Download Mode."/>

                                <Grid>
                                    <Grid.ColumnDefinitions>
                                        <ColumnDefinition Width="100"/>
                                        <ColumnDefinition Width="*"/>
                                        <ColumnDefinition Width="80"/>
                                    </Grid.ColumnDefinitions>
                                    <Grid.RowDefinitions>
                                        <RowDefinition Height="Auto"/>
                                        <RowDefinition Height="Auto"/>
                                    </Grid.RowDefinitions>

                                    <TextBlock Text="Firmware Dir:" Grid.Row="0" VerticalAlignment="Center"/>
                                    <TextBox x:Name="txtEdlFirmwareDir" Grid.Row="0" Grid.Column="1" Margin="4,2" Background="#374151" Foreground="White" BorderBrush="#4B5563" Padding="6,4"/>
                                    <Button x:Name="btnBrowseEdlDir" Content="Browse" Grid.Row="0" Grid.Column="2" Style="{StaticResource ActionButton}" Padding="8,4" Margin="2"/>

                                    <TextBlock Text="Firehose:" Grid.Row="1" VerticalAlignment="Center"/>
                                    <TextBox x:Name="txtFirehose" Grid.Row="1" Grid.Column="1" Margin="4,2" Background="#374151" Foreground="White" BorderBrush="#4B5563" Padding="6,4"/>
                                    <Button x:Name="btnBrowseFirehose" Content="Browse" Grid.Row="1" Grid.Column="2" Style="{StaticResource ActionButton}" Padding="8,4" Margin="2"/>
                                </Grid>

                                <StackPanel Orientation="Horizontal" Margin="0,12,0,0">
                                    <ComboBox x:Name="cmbEdlModel" Width="140" Margin="0,0,8,0" Background="#374151" Foreground="White" FontSize="13">
                                        <ComboBoxItem Content="SM-T505" IsSelected="True"/>
                                        <ComboBoxItem Content="SM-X216"/>
                                    </ComboBox>
                                    <Button x:Name="btnEdlDetect" Content="🔍 Detect EDL" Style="{StaticResource WarningButton}" Width="130"/>
                                    <Button x:Name="btnEdlFlash" Content="🔥 Start EDL Flash" Style="{StaticResource DangerButton}" Width="150" Margin="8,0,0,0"/>
                                </StackPanel>
                            </StackPanel>
                        </GroupBox>
                    </StackPanel>
                </ScrollViewer>
            </TabItem>

            <!-- Tab 4: Flash (Unisoc / SPD) -->
            <TabItem Header="📡 SPD Flash">
                <ScrollViewer VerticalScrollBarVisibility="Auto" Margin="4">
                    <StackPanel>
                        <GroupBox Header="📡 Unisoc/SPD Flash (ResearchDownload) — T509">
                            <StackPanel>
                                <Grid>
                                    <Grid.ColumnDefinitions>
                                        <ColumnDefinition Width="80"/>
                                        <ColumnDefinition Width="*"/>
                                        <ColumnDefinition Width="80"/>
                                    </Grid.ColumnDefinitions>

                                    <TextBlock Text="PAC File:" VerticalAlignment="Center"/>
                                    <TextBox x:Name="txtPacFile" Grid.Column="1" Margin="4,2" Background="#374151" Foreground="White" BorderBrush="#4B5563" Padding="6,4"/>
                                    <Button x:Name="btnBrowsePac" Content="Browse" Grid.Column="2" Style="{StaticResource ActionButton}" Padding="8,4" Margin="2"/>
                                </Grid>

                                <StackPanel Orientation="Horizontal" Margin="0,12,0,0">
                                    <Button x:Name="btnSpdDetect" Content="🔍 Detect SPD" Style="{StaticResource WarningButton}" Width="130"/>
                                    <Button x:Name="btnSpdFlash" Content="📡 Start SPD Flash" Style="{StaticResource DangerButton}" Width="150" Margin="8,0,0,0"/>
                                    <Button x:Name="btnSpdGui" Content="🖥️ Open ResearchDownload" Style="{StaticResource ActionButton}" Width="200" Margin="8,0,0,0"/>
                                </StackPanel>
                            </StackPanel>
                        </GroupBox>
                    </StackPanel>
                </ScrollViewer>
            </TabItem>

            <!-- Tab 5: Drivers -->
            <TabItem Header="💿 Drivers">
                <ScrollViewer VerticalScrollBarVisibility="Auto" Margin="4">
                    <StackPanel>
                        <GroupBox Header="💿 USB Driver Installation">
                            <StackPanel>
                                <TextBlock Text="Install drivers required for each tablet model:" Foreground="#D1D5DB" Margin="0,0,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnDrvSamsung" Content="📱 Samsung USB Driver" Style="{StaticResource ActionButton}"/>
                                    <Button x:Name="btnDrvQualcomm" Content="📡 Qualcomm 9008 Driver" Style="{StaticResource ActionButton}"/>
                                    <Button x:Name="btnDrvSpd" Content="📡 SPD USB Driver" Style="{StaticResource ActionButton}"/>
                                    <Button x:Name="btnDrvMtk" Content="📡 MediaTek VCOM Driver" Style="{StaticResource ActionButton}"/>
                                    <Button x:Name="btnDrvUsbdk" Content="🔌 UsbDk" Style="{StaticResource ActionButton}"/>
                                </WrapPanel>
                                <Separator Margin="0,10" Background="#374151"/>
                                <TextBlock Text="Install all drivers for a specific model:" Foreground="#D1D5DB" Margin="0,0,0,8"/>
                                <WrapPanel>
                                    <Button x:Name="btnDrvAllT505" Content="📦 All for T505" Style="{StaticResource SuccessButton}" Width="150"/>
                                    <Button x:Name="btnDrvAllT509" Content="📦 All for T509" Style="{StaticResource SuccessButton}" Width="150"/>
                                    <Button x:Name="btnDrvAllX216" Content="📦 All for X216" Style="{StaticResource SuccessButton}" Width="150"/>
                                </WrapPanel>
                                <Separator Margin="0,10" Background="#374151"/>
                                <Button x:Name="btnDrvCheck" Content="🔍 Check Installed Drivers" Style="{StaticResource ActionButton}" HorizontalAlignment="Left"/>
                            </StackPanel>
                        </GroupBox>
                    </StackPanel>
                </ScrollViewer>
            </TabItem>
        </TabControl>

        <!-- Progress Bar -->
        <Border Grid.Row="3" Background="#111827" Padding="12,6">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <ProgressBar x:Name="progressBar" Height="6" Background="#374151" Foreground="#3B82F6" Minimum="0" Maximum="100" Value="0"/>
                <TextBlock x:Name="lblStatus" Grid.Column="1" Text="Ready" Foreground="#9CA3AF" FontSize="11" Margin="12,0,0,0" VerticalAlignment="Center"/>
            </Grid>
        </Border>

        <!-- Log Panel -->
        <Border Grid.Row="4" Background="#0D1117" Padding="8,4">
            <Grid>
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="*"/>
                </Grid.RowDefinitions>
                <Grid>
                    <TextBlock Text="📋 Log" FontSize="11" Foreground="#6B7280"/>
                    <Button x:Name="btnClearLog" Content="Clear" HorizontalAlignment="Right"
                            Background="Transparent" Foreground="#6B7280" BorderThickness="0" FontSize="10" Cursor="Hand" Padding="8,2"/>
                </Grid>
                <TextBox x:Name="txtLog" Grid.Row="1" IsReadOnly="True" TextWrapping="Wrap"
                         VerticalScrollBarVisibility="Auto" Background="#0D1117" Foreground="#A5F3FC"
                         BorderThickness="0" FontFamily="Consolas" FontSize="11" Margin="0,4,0,0"/>
            </Grid>
        </Border>
    </Grid>
</Window>
"@

# ---------------------------------------------------------------- Create Window
$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

# ---------------------------------------------------------------- Find Controls
$controls = @{}
$xaml.SelectNodes('//*[@*[contains(translate(name(),"X","x"),"x:Name")]]') | ForEach-Object {
    $name = $_.GetAttribute('x:Name')
    if ($name) { $controls[$name] = $window.FindName($name) }
}

# ---------------------------------------------------------------- Helper Functions

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $timestamp = Get-Date -Format 'HH:mm:ss'
    $prefix = switch ($Level) {
        'ERROR'   { '❌' }
        'SUCCESS' { '✅' }
        'WARNING' { '⚠️' }
        default   { 'ℹ️' }
    }
    $controls['txtLog'].AppendText("[$timestamp] $prefix $Message`r`n")
    $controls['txtLog'].ScrollToEnd()
}

function Set-Status {
    param([string]$Text, [int]$Progress = -1)
    $controls['lblStatus'].Text = $Text
    if ($Progress -ge 0) { $controls['progressBar'].Value = $Progress }
}

function Show-BrowseDialog {
    param([string]$Filter = 'All Files (*.*)|*.*', [string]$Title = 'Select File')
    $dialog = New-Object Microsoft.Win32.OpenFileDialog
    $dialog.Filter = $Filter
    $dialog.Title = $Title
    if ($dialog.ShowDialog() -eq $true) { return $dialog.FileName }
    return $null
}

function Show-FolderDialog {
    param([string]$Description = 'Select Folder')
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = $Description
    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { return $dialog.SelectedPath }
    return $null
}

function Confirm-Action {
    param([string]$Message, [string]$Title = 'Confirm')
    $result = [System.Windows.MessageBox]::Show($Message, $Title,
        [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Warning)
    $result -eq [System.Windows.MessageBoxResult]::Yes
}

function Show-InputDialog {
    param([string]$Prompt, [string]$Title = 'Input', [string]$Default = '')
    # Simple input dialog using WPF
    $inputWindow = New-Object System.Windows.Window
    $inputWindow.Title = $Title
    $inputWindow.Width = 400
    $inputWindow.Height = 180
    $inputWindow.WindowStartupLocation = 'CenterOwner'
    $inputWindow.Owner = $window
    $inputWindow.Background = [System.Windows.Media.BrushConverter]::new().ConvertFrom('#1E1E2E')
    $inputWindow.Foreground = [System.Windows.Media.Brushes]::White
    $inputWindow.ResizeMode = 'NoResize'

    $stack = New-Object System.Windows.Controls.StackPanel
    $stack.Margin = [System.Windows.Thickness]::new(16)

    $label = New-Object System.Windows.Controls.TextBlock
    $label.Text = $Prompt
    $label.Foreground = [System.Windows.Media.Brushes]::White
    $label.Margin = [System.Windows.Thickness]::new(0,0,0,8)
    $stack.Children.Add($label)

    $textBox = New-Object System.Windows.Controls.TextBox
    $textBox.Text = $Default
    $textBox.FontSize = 14
    $textBox.Padding = [System.Windows.Thickness]::new(8,6,8,6)
    $textBox.Background = [System.Windows.Media.BrushConverter]::new().ConvertFrom('#374151')
    $textBox.Foreground = [System.Windows.Media.Brushes]::White
    $textBox.BorderBrush = [System.Windows.Media.BrushConverter]::new().ConvertFrom('#4B5563')
    $stack.Children.Add($textBox)

    $btnPanel = New-Object System.Windows.Controls.StackPanel
    $btnPanel.Orientation = 'Horizontal'
    $btnPanel.HorizontalAlignment = 'Right'
    $btnPanel.Margin = [System.Windows.Thickness]::new(0,12,0,0)

    $okBtn = New-Object System.Windows.Controls.Button
    $okBtn.Content = 'OK'
    $okBtn.Width = 80
    $okBtn.Padding = [System.Windows.Thickness]::new(0,6,0,6)
    $okBtn.Add_Click({ $inputWindow.DialogResult = $true; $inputWindow.Close() })
    $btnPanel.Children.Add($okBtn)

    $cancelBtn = New-Object System.Windows.Controls.Button
    $cancelBtn.Content = 'Cancel'
    $cancelBtn.Width = 80
    $cancelBtn.Margin = [System.Windows.Thickness]::new(8,0,0,0)
    $cancelBtn.Padding = [System.Windows.Thickness]::new(0,6,0,6)
    $cancelBtn.Add_Click({ $inputWindow.DialogResult = $false; $inputWindow.Close() })
    $btnPanel.Children.Add($cancelBtn)

    $stack.Children.Add($btnPanel)
    $inputWindow.Content = $stack

    if ($inputWindow.ShowDialog() -eq $true) { return $textBox.Text }
    return $null
}

# Track current device state
$script:currentSerial = $null
$script:currentModel = $null
$script:currentInstanceId = $null
$script:isRunning = $false
$script:cancelRequested = $false

# ---------------------------------------------------------------- Event Handlers

# Detect Device
$controls['btnDetect'].Add_Click({
    Set-Status 'Detecting devices...' 10
    Write-Log 'Scanning for connected devices...'
    try {
        # Try ADB first
        if (Test-Path -LiteralPath (Join-Path $platformTools 'adb.exe') -PathType Leaf) {
            $devices = @(Invoke-TabletAdb -PlatformTools $platformTools -Operation Detect)
            if ($devices.Count -gt 0) {
                $dev = $devices[0]
                $script:currentSerial = $dev.Serial
                $controls['lblDevice'].Text = $dev.Device
                $controls['lblDevice'].Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFrom('#22C55E')
                $controls['lblModel'].Text = $dev.Model
                $controls['lblSerial'].Text = $dev.Serial
                $controls['lblConnection'].Text = 'ADB (' + $dev.State + ')'
                $script:currentModel = $dev.Model
                Write-Log ('Device found: ' + $dev.Model + ' (' + $dev.Serial + ') via ADB') 'SUCCESS'
                Set-Status ('Connected: ' + $dev.Model) 100
                return
            }
        }

        # Try MTP
        $mtpDevices = @(Get-TabletMtp)
        if ($mtpDevices.Count -gt 0) {
            $mtp = $mtpDevices[0]
            $script:currentInstanceId = $mtp.InstanceId
            $controls['lblDevice'].Text = $mtp.FriendlyName
            $controls['lblDevice'].Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFrom('#F59E0B')
            $controls['lblModel'].Text = 'MTP'
            $controls['lblConnection'].Text = 'MTP'
            Write-Log ('MTP device found: ' + $mtp.FriendlyName) 'SUCCESS'
            Set-Status ('MTP: ' + $mtp.FriendlyName) 100
            return
        }

        # Try COM ports (EDL/SPD)
        $comPorts = @(Get-TabletCom)
        $edl = @($comPorts | Where-Object { $_.Vid -eq '05C6' -and $_.Pid -eq '9008' })
        if ($edl.Count -gt 0) {
            $controls['lblDevice'].Text = 'Qualcomm EDL 9008'
            $controls['lblDevice'].Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFrom('#EF4444')
            $controls['lblModel'].Text = 'EDL Mode'
            $controls['lblConnection'].Text = $edl[0].Port
            Write-Log ('EDL 9008 device on ' + $edl[0].Port) 'WARNING'
            Set-Status 'EDL 9008 detected' 100
            return
        }

        $spd = @($comPorts | Where-Object { $_.Vid -eq '1782' })
        if ($spd.Count -gt 0) {
            $controls['lblDevice'].Text = 'Unisoc/SPD Download'
            $controls['lblDevice'].Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFrom('#EF4444')
            $controls['lblModel'].Text = 'SPD Mode'
            $controls['lblConnection'].Text = $spd[0].Port
            Write-Log ('SPD device on ' + $spd[0].Port) 'WARNING'
            Set-Status 'SPD download mode detected' 100
            return
        }

        $controls['lblDevice'].Text = 'Not Connected'
        $controls['lblDevice'].Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFrom('#F59E0B')
        Write-Log 'No device detected. Connect a tablet via USB.' 'WARNING'
        Set-Status 'No device found' 0
    } catch {
        Write-Log ('Detection error: ' + $_.Exception.Message) 'ERROR'
        Set-Status 'Detection failed' 0
    }
})

# Stop button
$controls['btnStop'].Add_Click({
    $script:cancelRequested = $true
    Write-Log 'Stop requested by user.' 'WARNING'
    Set-Status 'Stopping...'
})

# Clear log
$controls['btnClearLog'].Add_Click({ $controls['txtLog'].Clear() })

# ---- Device tab buttons ----
$controls['btnReadInfo'].Add_Click({
    try {
        if (!$script:currentInstanceId) { throw 'No MTP device detected. Click Detect Device first.' }
        $result = Invoke-SamsungMtpAdbButton -Id 'mtp-info' -InstanceId $script:currentInstanceId
        Write-Log ($result.Message) $(if ($result.State -eq 'Completed') { 'SUCCESS' } else { 'WARNING' })
        if ($result.Data) {
            Write-Log ('  Name: ' + $result.Data.FriendlyName)
            Write-Log ('  VID:PID: ' + $result.Data.Vid + ':' + $result.Data.Pid)
            Write-Log ('  USB Serial: ' + $result.Data.UsbSerial)
            Write-Log ('  Driver: ' + $result.Data.DriverProvider + ' v' + $result.Data.DriverVersion)
        }
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

$controls['btnReadAdb'].Add_Click({
    try {
        if (!$script:currentSerial) { throw 'No ADB device detected. Click Detect Device first.' }
        Set-Status 'Reading device info...' 30
        $info = @(Invoke-TabletAdb -PlatformTools $platformTools -Serial $script:currentSerial -Operation ReadInfo)
        foreach ($prop in $info) {
            Write-Log ('  ' + $prop.Property + ' = ' + $prop.Value)
        }
        Write-Log 'Device info read completed.' 'SUCCESS'
        Set-Status 'Info read complete' 100
    } catch { Write-Log $_.Exception.Message 'ERROR'; Set-Status 'Failed' 0 }
})

$controls['btnScanUsb'].Add_Click({
    try {
        Set-Status 'Scanning USB/COM...' 20
        $connections = @(Get-TabletConnection)
        Write-Log ('Found ' + $connections.Count + ' USB devices:')
        foreach ($c in $connections) {
            Write-Log ('  [' + $c.Class + '] ' + $c.FriendlyName + ' (VID:' + $c.Vid + ' PID:' + $c.Pid + ')')
        }
        $comPorts = @(Get-TabletCom)
        if ($comPorts.Count -gt 0) {
            Write-Log ('COM Ports:')
            foreach ($p in $comPorts) {
                Write-Log ('  ' + $p.Port + ': ' + $p.FriendlyName + ' (' + $p.Class + ')')
            }
        }
        Set-Status 'Scan complete' 100
    } catch { Write-Log $_.Exception.Message 'ERROR'; Set-Status 'Scan failed' 0 }
})

$controls['btnReboot'].Add_Click({
    if (!$script:currentSerial) { Write-Log 'No ADB device. Click Detect first.' 'ERROR'; return }
    if (!(Confirm-Action 'Reboot the device?')) { return }
    try {
        $result = Invoke-SamsungMtpAdbButton -Id 'reboot' -PlatformTools $platformTools -Serial $script:currentSerial -ConfirmReboot
        Write-Log $result.Message $(if ($result.State -eq 'Requested') { 'SUCCESS' } else { 'ERROR' })
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

$controls['btnDownloadMode'].Add_Click({
    if (!$script:currentSerial) { Write-Log 'No ADB device. Click Detect first.' 'ERROR'; return }
    if (!(Confirm-Action 'Enter Download Mode? Device will reboot.')) { return }
    try {
        $result = Invoke-SamsungMtpAdbButton -Id 'download' -PlatformTools $platformTools -Serial $script:currentSerial -ConfirmReboot
        Write-Log $result.Message $(if ($result.State -eq 'Requested') { 'SUCCESS' } else { 'ERROR' })
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

$controls['btnRecoveryMode'].Add_Click({
    if (!$script:currentSerial) { Write-Log 'No ADB device. Click Detect first.' 'ERROR'; return }
    if (!(Confirm-Action 'Enter Recovery Mode? Device will reboot.')) { return }
    try {
        $data = Invoke-TabletAdb -PlatformTools $platformTools -Serial $script:currentSerial -Operation Reboot -RebootTarget recovery
        Write-Log 'Recovery mode request sent.' 'SUCCESS'
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

# Repair buttons
$controls['btnRepairSerial'].Add_Click({
    if (!$script:currentSerial) { Write-Log 'No ADB device.' 'ERROR'; return }
    try {
        $result = Invoke-SamsungMtpAdbButton -Id 'repair-serial' -PlatformTools $platformTools -Serial $script:currentSerial
        Write-Log $result.Message $(if ($result.State -eq 'OK') { 'SUCCESS' } else { 'WARNING' })
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

$controls['btnChangeSn'].Add_Click({
    if (!$script:currentSerial) { Write-Log 'No ADB device.' 'ERROR'; return }
    $newSn = Show-InputDialog -Prompt 'Enter new Serial Number (8-20 alphanumeric):' -Title 'Change Serial Number'
    if (!$newSn) { return }
    if (!(Confirm-Action ('Change serial to: ' + $newSn + '? This requires root access.'))) { return }
    try {
        $result = Invoke-SamsungMtpAdbButton -Id 'change-sn' -PlatformTools $platformTools -Serial $script:currentSerial -NewValue $newSn
        Write-Log $result.Message $(if ($result.State -eq 'Completed') { 'SUCCESS' } else { 'WARNING' })
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

$controls['btnChangeCsc'].Add_Click({
    if (!$script:currentSerial) { Write-Log 'No ADB device.' 'ERROR'; return }
    $newCsc = Show-InputDialog -Prompt 'Enter new CSC code (e.g. EGY, XSG, OXM):' -Title 'Change CSC'
    if (!$newCsc) { return }
    if (!(Confirm-Action ('Change CSC to: ' + $newCsc + '?'))) { return }
    try {
        $result = Invoke-SamsungMtpAdbButton -Id 'change-csc' -PlatformTools $platformTools -Serial $script:currentSerial -NewValue $newCsc
        Write-Log $result.Message $(if ($result.State -eq 'Requested') { 'SUCCESS' } else { 'WARNING' })
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

$controls['btnFactoryReset'].Add_Click({
    if (!$script:currentSerial) { Write-Log 'No ADB device.' 'ERROR'; return }
    if (!(Confirm-Action '⚠️ FACTORY RESET will erase ALL data on the device. Are you sure?')) { return }
    if (!(Confirm-Action 'This action CANNOT be undone. Confirm factory reset?')) { return }
    try {
        $adb = Resolve-TabletAdbPath -PlatformTools $platformTools
        $result = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $script:currentSerial, 'shell', 'am', 'broadcast', '-a', 'android.intent.action.MASTER_CLEAR')
        if ($result.ExitCode -eq 0) {
            Write-Log 'Factory reset command sent. Device will erase and restart.' 'SUCCESS'
        } else {
            Write-Log ('Factory reset failed: ' + $result.Text) 'ERROR'
        }
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

# Security buttons
$controls['btnRemoveMdm'].Add_Click({
    if (!$script:currentSerial) { Write-Log 'No ADB device.' 'ERROR'; return }
    if (!(Confirm-Action 'Remove MDM packages from the device?')) { return }
    try {
        $result = Invoke-SamsungMtpAdbButton -Id 'remove-mdm' -PlatformTools $platformTools -Serial $script:currentSerial
        Write-Log $result.Message $(if ($result.State -eq 'Completed') { 'SUCCESS' } else { 'WARNING' })
        if ($result.Data) {
            if ($result.Data.Removed.Count -gt 0) { Write-Log ('  Removed: ' + ($result.Data.Removed -join ', ')) }
            if ($result.Data.Failed.Count -gt 0) { Write-Log ('  Failed: ' + ($result.Data.Failed -join ', ')) 'WARNING' }
        }
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

$controls['btnAllianceQr'].Add_Click({
    if (!$script:currentSerial) { Write-Log 'No ADB device.' 'ERROR'; return }
    try {
        $result = Invoke-SamsungMtpAdbButton -Id 'alliance-qr' -PlatformTools $platformTools -Serial $script:currentSerial
        Write-Log $result.Message $(if ($result.State -eq 'Launched') { 'SUCCESS' } else { 'WARNING' })
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

$controls['btnEnableAdb'].Add_Click({
    if (!$script:currentSerial) { Write-Log 'No ADB device.' 'ERROR'; return }
    try {
        $result = Invoke-SamsungMtpAdbButton -Id 'enable-adb-qr' -PlatformTools $platformTools -Serial $script:currentSerial
        Write-Log $result.Message $(if ($result.State -eq 'Completed') { 'SUCCESS' } else { 'WARNING' })
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

# ---- Flash Samsung tab ----
$firmwareFilter = 'Samsung Firmware (*.tar.md5;*.tar)|*.tar.md5;*.tar|All Files (*.*)|*.*'
$controls['btnBrowseBL'].Add_Click({ $f = Show-BrowseDialog -Filter $firmwareFilter -Title 'Select BL file'; if ($f) { $controls['txtBL'].Text = $f } })
$controls['btnBrowseAP'].Add_Click({ $f = Show-BrowseDialog -Filter $firmwareFilter -Title 'Select AP file'; if ($f) { $controls['txtAP'].Text = $f } })
$controls['btnBrowseCP'].Add_Click({ $f = Show-BrowseDialog -Filter $firmwareFilter -Title 'Select CP file'; if ($f) { $controls['txtCP'].Text = $f } })
$controls['btnBrowseCSC'].Add_Click({ $f = Show-BrowseDialog -Filter $firmwareFilter -Title 'Select CSC file'; if ($f) { $controls['txtCSC'].Text = $f } })

$controls['btnStartFlash'].Add_Click({
    $fwFiles = @($controls['txtBL'].Text, $controls['txtAP'].Text, $controls['txtCP'].Text, $controls['txtCSC'].Text) | Where-Object { $_ -ne '' }
    if ($fwFiles.Count -eq 0) { Write-Log 'Select at least one firmware file (AP is required).' 'ERROR'; return }
    $model = ($controls['cmbFlashModel'].SelectedItem).Content
    if (!(Confirm-Action ("Flash $model with $($fwFiles.Count) firmware file(s)? Device must be in Download Mode."))) { return }
    try {
        Set-Status 'Flashing...' 10
        Write-Log ('Starting Samsung flash for ' + $model + '...') 'WARNING'
        $result = Start-SamsungFlash -FirmwareFiles $fwFiles -EnginesRoot $enginesRoot -Model $model
        Write-Log $result.Message $(if ($result.State -eq 'Completed') { 'SUCCESS' } else { 'ERROR' })
        Set-Status $result.State $(if ($result.State -eq 'Completed') { 100 } else { 0 })
    } catch { Write-Log $_.Exception.Message 'ERROR'; Set-Status 'Flash failed' 0 }
})

# ---- EDL tab ----
$controls['btnBrowseEdlDir'].Add_Click({ $f = Show-FolderDialog -Description 'Select Qualcomm firmware directory'; if ($f) { $controls['txtEdlFirmwareDir'].Text = $f } })
$controls['btnBrowseFirehose'].Add_Click({ $f = Show-BrowseDialog -Filter 'Firehose (*.mbn)|*.mbn|All (*.*)|*.*' -Title 'Select firehose programmer'; if ($f) { $controls['txtFirehose'].Text = $f } })

$controls['btnEdlDetect'].Add_Click({
    try {
        if (Test-QualcommEdlMode) {
            $port = Get-QualcommEdlPort
            Write-Log ('EDL 9008 device detected on ' + $port.Port + ': ' + $port.FriendlyName) 'SUCCESS'
        } else {
            Write-Log 'No EDL 9008 device detected.' 'WARNING'
        }
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

$controls['btnEdlFlash'].Add_Click({
    $fwDir = $controls['txtEdlFirmwareDir'].Text
    if ([string]::IsNullOrWhiteSpace($fwDir)) { Write-Log 'Select firmware directory first.' 'ERROR'; return }
    $model = ($controls['cmbEdlModel'].SelectedItem).Content
    $firehose = $controls['txtFirehose'].Text
    if (!(Confirm-Action ("EDL flash $model? This is emergency recovery mode."))) { return }
    try {
        Set-Status 'EDL flashing...' 10
        Write-Log ('Starting EDL flash for ' + $model + '...') 'WARNING'
        $params = @{ FirmwareDir = $fwDir; EnginesRoot = $enginesRoot; Model = $model }
        if (![string]::IsNullOrWhiteSpace($firehose)) { $params['FirehosePath'] = $firehose }
        $result = Start-QualcommEdlFlash @params
        Write-Log $result.Message $(if ($result.State -eq 'Completed') { 'SUCCESS' } else { 'ERROR' })
        Set-Status $result.State $(if ($result.State -eq 'Completed') { 100 } else { 0 })
    } catch { Write-Log $_.Exception.Message 'ERROR'; Set-Status 'EDL flash failed' 0 }
})

# ---- SPD tab ----
$controls['btnBrowsePac'].Add_Click({ $f = Show-BrowseDialog -Filter 'PAC Firmware (*.pac)|*.pac|All (*.*)|*.*' -Title 'Select PAC firmware'; if ($f) { $controls['txtPacFile'].Text = $f } })

$controls['btnSpdDetect'].Add_Click({
    try {
        if (Test-UnisocSpdMode) {
            $dev = Get-UnisocSpdDevice
            Write-Log ('SPD device detected: ' + $dev.FriendlyName + ' (VID:' + $dev.Vid + ')') 'SUCCESS'
        } else {
            Write-Log 'No SPD device detected.' 'WARNING'
        }
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

$controls['btnSpdFlash'].Add_Click({
    $pac = $controls['txtPacFile'].Text
    if ([string]::IsNullOrWhiteSpace($pac)) { Write-Log 'Select a PAC firmware file first.' 'ERROR'; return }
    if (!(Confirm-Action 'Flash SM-T509 via SPD? Device must be in SPD download mode.')) { return }
    try {
        Set-Status 'SPD flashing...' 10
        Write-Log 'Starting SPD flash for SM-T509...' 'WARNING'
        $result = Start-UnisocFlash -PacPath $pac -EnginesRoot $enginesRoot
        Write-Log $result.Message $(if ($result.State -eq 'Completed') { 'SUCCESS' } else { 'ERROR' })
        Set-Status $result.State $(if ($result.State -eq 'Completed') { 100 } else { 0 })
    } catch { Write-Log $_.Exception.Message 'ERROR'; Set-Status 'SPD flash failed' 0 }
})

$controls['btnSpdGui'].Add_Click({
    try {
        $result = Start-ResearchDownloadGui -EnginesRoot $enginesRoot
        Write-Log $result.Message 'SUCCESS'
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

# ---- Driver tab ----
$controls['btnDrvSamsung'].Add_Click({
    if (!(Confirm-Action 'Install Samsung USB drivers? Requires Administrator.')) { return }
    try { $r = Install-TabletDriver -DriverId 'samsung-usb' -EnginesRoot $enginesRoot; Write-Log $r.Message $(if ($r.State -eq 'Installed') { 'SUCCESS' } else { 'ERROR' }) }
    catch { Write-Log $_.Exception.Message 'ERROR' }
})
$controls['btnDrvQualcomm'].Add_Click({
    if (!(Confirm-Action 'Install Qualcomm USB drivers?')) { return }
    try { $r = Install-TabletDriver -DriverId 'qualcomm-usb' -EnginesRoot $enginesRoot; Write-Log $r.Message $(if ($r.State -eq 'Installed') { 'SUCCESS' } else { 'ERROR' }) }
    catch { Write-Log $_.Exception.Message 'ERROR' }
})
$controls['btnDrvSpd'].Add_Click({
    if (!(Confirm-Action 'Install SPD USB drivers?')) { return }
    try { $r = Install-TabletDriver -DriverId 'spd-usb' -EnginesRoot $enginesRoot; Write-Log $r.Message $(if ($r.State -eq 'Installed') { 'SUCCESS' } else { 'ERROR' }) }
    catch { Write-Log $_.Exception.Message 'ERROR' }
})
$controls['btnDrvMtk'].Add_Click({
    if (!(Confirm-Action 'Install MediaTek VCOM drivers?')) { return }
    try { $r = Install-TabletDriver -DriverId 'mediatek-vcom' -EnginesRoot $enginesRoot; Write-Log $r.Message $(if ($r.State -eq 'Installed') { 'SUCCESS' } else { 'ERROR' }) }
    catch { Write-Log $_.Exception.Message 'ERROR' }
})
$controls['btnDrvUsbdk'].Add_Click({
    if (!(Confirm-Action 'Install UsbDk driver?')) { return }
    try { $r = Install-TabletDriver -DriverId 'usbdk' -EnginesRoot $enginesRoot; Write-Log $r.Message $(if ($r.State -eq 'Installed') { 'SUCCESS' } else { 'ERROR' }) }
    catch { Write-Log $_.Exception.Message 'ERROR' }
})

$controls['btnDrvAllT505'].Add_Click({
    if (!(Confirm-Action 'Install all drivers for SM-T505 (Samsung + Qualcomm + UsbDk)?')) { return }
    try {
        Write-Log 'Installing drivers for SM-T505...'
        $results = Install-TabletModelDrivers -Model 'SM-T505' -EnginesRoot $enginesRoot
        foreach ($r in $results) { Write-Log ('  ' + $r.DriverId + ': ' + $r.Message) $(if ($r.State -eq 'Installed') { 'SUCCESS' } else { 'ERROR' }) }
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})
$controls['btnDrvAllT509'].Add_Click({
    if (!(Confirm-Action 'Install all drivers for SM-T509 (Samsung + SPD)?')) { return }
    try {
        Write-Log 'Installing drivers for SM-T509...'
        $results = Install-TabletModelDrivers -Model 'SM-T509' -EnginesRoot $enginesRoot
        foreach ($r in $results) { Write-Log ('  ' + $r.DriverId + ': ' + $r.Message) $(if ($r.State -eq 'Installed') { 'SUCCESS' } else { 'ERROR' }) }
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})
$controls['btnDrvAllX216'].Add_Click({
    if (!(Confirm-Action 'Install all drivers for SM-X216 (Samsung + Qualcomm + UsbDk)?')) { return }
    try {
        Write-Log 'Installing drivers for SM-X216...'
        $results = Install-TabletModelDrivers -Model 'SM-X216' -EnginesRoot $enginesRoot
        foreach ($r in $results) { Write-Log ('  ' + $r.DriverId + ': ' + $r.Message) $(if ($r.State -eq 'Installed') { 'SUCCESS' } else { 'ERROR' }) }
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

$controls['btnDrvCheck'].Add_Click({
    try {
        Write-Log 'Checking installed drivers...'
        $drivers = Get-TabletDriverList -EnginesRoot $enginesRoot
        foreach ($d in $drivers) {
            $icon = switch ($d.Status) { 'Installed' { '✅' }; 'FileMissing' { '❌' }; default { '⬜' } }
            Write-Log ('  ' + $icon + ' ' + $d.Name + ' — ' + $d.Status)
        }
    } catch { Write-Log $_.Exception.Message 'ERROR' }
})

# ---------------------------------------------------------------- Initialize and Show
Write-Log 'العالمي تابلت — Alalmie Tablet Maintenance Tool started.' 'SUCCESS'
Write-Log ('Engines root: ' + $enginesRoot)
Write-Log ('Platform tools: ' + $platformTools)
Write-Log 'Supported models: SM-T505, SM-T509, SM-X216'
Set-Status 'Ready — Click Detect Device to start'

$window.ShowDialog() | Out-Null
