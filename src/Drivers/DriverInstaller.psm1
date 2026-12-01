# USB Driver Installer module
# Installs Samsung, Qualcomm, MediaTek, and SPD USB drivers from engines folder.
# Windows PowerShell 5.1 — requires Administrator privileges for driver installation.

Import-Module (Join-Path $PSScriptRoot '../Connectivity/TabletConnectivity.psm1') -ErrorAction Stop

# ---------------------------------------------------------------- private helpers

function Test-AdminPrivileges {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Invoke-InstallerProcess {
    param(
        [Parameter(Mandatory)][string]$Exe,
        [string[]]$Arguments = @(),
        [int]$TimeoutSeconds = 300,
        [string]$WorkingDirectory
    )
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = ($Arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    if ($WorkingDirectory) { $psi.WorkingDirectory = $WorkingDirectory }

    $proc = [System.Diagnostics.Process]::Start($psi)
    $stdout = $proc.StandardOutput.ReadToEnd()
    $stderr = $proc.StandardError.ReadToEnd()
    $exited = $proc.WaitForExit($TimeoutSeconds * 1000)
    if (!$exited) {
        try { $proc.Kill() } catch {}
        throw ('Installer timed out after ' + $TimeoutSeconds + 's: ' + $Exe)
    }
    [pscustomobject]@{ ExitCode = $proc.ExitCode; Stdout = $stdout; Stderr = $stderr }
}

# ---------------------------------------------------------------- driver definitions

function Get-DriverDefinitions {
    param([Parameter(Mandatory)][string]$EnginesRoot)

    @(
        [pscustomobject]@{
            Id          = 'samsung-usb'
            Name        = 'Samsung USB Driver'
            Description = 'Samsung Mobile USB drivers for ADB, MTP, Download Mode'
            Models      = @('SM-T505', 'SM-X216', 'SM-T509')
            SourceFile  = 'Samsung_USB_Driver.part00'  # needs rejoining
            InstallerExe = $null  # set after rejoin
            SilentArgs  = @('/S')  # NSIS silent install
            Status      = 'NotInstalled'
            NeedsRejoin = $true
        },
        [pscustomobject]@{
            Id          = 'qualcomm-usb'
            Name        = 'Qualcomm USB Kernel Drivers'
            Description = 'Qualcomm 9008 EDL USB drivers'
            Models      = @('SM-T505', 'SM-X216')
            SourceFile  = 'qcom_usb_kernel_drivers_x64.exe'
            InstallerExe = Join-Path $EnginesRoot 'qcom_usb_kernel_drivers_x64.exe'
            SilentArgs  = @()
            Status      = 'NotInstalled'
            NeedsRejoin = $false
        },
        [pscustomobject]@{
            Id          = 'spd-usb'
            Name        = 'SPD USB Drivers'
            Description = 'Spreadtrum/Unisoc USB drivers for SPD download mode'
            Models      = @('SM-T509')
            SourceFile  = 'SPD_Driver_R4.24.2705.zip'
            InstallerExe = $null  # needs extraction
            SilentArgs  = @()
            Status      = 'NotInstalled'
            NeedsRejoin = $false
        },
        [pscustomobject]@{
            Id          = 'mediatek-vcom'
            Name        = 'MediaTek USB VCOM Drivers'
            Description = 'MediaTek preloader USB VCOM drivers'
            Models      = @()  # not used by current models but available
            SourceFile  = 'MediaTek_USB_VCOM_drivers.rar'
            InstallerExe = $null  # needs extraction
            SilentArgs  = @()
            Status      = 'NotInstalled'
            NeedsRejoin = $false
        },
        [pscustomobject]@{
            Id          = 'usbdk'
            Name        = 'UsbDk (USB Development Kit)'
            Description = 'Generic USB passthrough driver used by libusb/Heimdall'
            Models      = @('SM-T505', 'SM-X216')
            SourceFile  = 'UsbDk_1.0.22_x64.msi'
            InstallerExe = Join-Path $EnginesRoot 'UsbDk_1.0.22_x64.msi'
            SilentArgs  = @('/quiet', '/norestart')
            Status      = 'NotInstalled'
            NeedsRejoin = $false
        }
    )
}

# ---------------------------------------------------------------- public functions

<#
.SYNOPSIS
Gets the list of available drivers and their installation status.
.PARAMETER EnginesRoot
Path to the engines folder.
.PARAMETER Model
Optional: filter drivers relevant to a specific model.
#>
function Get-TabletDriverList {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$EnginesRoot,
        [string]$Model
    )
    $drivers = Get-DriverDefinitions -EnginesRoot $EnginesRoot

    # Check which are already installed by looking at PnP drivers
    $installed = @()
    try {
        $installed = @(Get-CimInstance Win32_PnPSignedDriver -ErrorAction SilentlyContinue |
            Select-Object -ExpandProperty DriverProviderName -Unique)
    } catch {}

    foreach ($driver in $drivers) {
        if ($installed -match 'Samsung' -and $driver.Id -eq 'samsung-usb') { $driver.Status = 'Installed' }
        if ($installed -match 'Qualcomm' -and $driver.Id -eq 'qualcomm-usb') { $driver.Status = 'Installed' }
        if ($installed -match 'Spreadtrum|SPRD' -and $driver.Id -eq 'spd-usb') { $driver.Status = 'Installed' }
        if ($installed -match 'MediaTek' -and $driver.Id -eq 'mediatek-vcom') { $driver.Status = 'Installed' }
        if ($installed -match 'UsbDk|Red Hat' -and $driver.Id -eq 'usbdk') { $driver.Status = 'Installed' }

        # Check if source file exists
        $src = Join-Path $EnginesRoot $driver.SourceFile
        if (!(Test-Path -LiteralPath $src -PathType Leaf)) { $driver.Status = 'FileMissing' }
    }

    if ($Model) {
        $drivers = @($drivers | Where-Object { $_.Models -contains $Model -or $_.Models.Count -eq 0 })
    }

    $drivers
}

<#
.SYNOPSIS
Rejoins the split Samsung USB Driver installer.
.DESCRIPTION
Samsung USB driver is split across part00 and part01 due to GitHub file size limits.
This function joins them back into the original NSIS installer.
#>
function Join-SamsungUsbDriver {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$EnginesRoot
    )

    $part0 = Join-Path $EnginesRoot 'Samsung_USB_Driver.part00'
    $part1 = Join-Path $EnginesRoot 'Samsung_USB_Driver.part01'
    $output = Join-Path $EnginesRoot 'SAMSUNG_USB_Driver_v1.9.5.0.exe'

    if (Test-Path -LiteralPath $output -PathType Leaf) {
        Write-Verbose 'Samsung USB driver already joined.'
        return $output
    }

    if (!(Test-Path -LiteralPath $part0)) { throw ('Part 0 missing: ' + $part0) }
    if (!(Test-Path -LiteralPath $part1)) { throw ('Part 1 missing: ' + $part1) }

    # Use cmd /c copy /b for binary join
    $result = & cmd.exe /c "copy /b `"$part0`" + `"$part1`" `"$output`"" 2>&1
    if (!(Test-Path -LiteralPath $output -PathType Leaf)) {
        throw ('Failed to rejoin Samsung USB driver: ' + ($result -join ' '))
    }

    # Verify hash
    $hash = (Get-FileHash -LiteralPath $output -Algorithm SHA256).Hash
    $expected = '0ECC9E47D836A7CFF7215EC9CDF33DC7F3E416A7D5EDEDAD522B978B2EB84A20'
    if ($hash -ne $expected) {
        Remove-Item -LiteralPath $output -Force -ErrorAction SilentlyContinue
        throw ('Samsung USB driver SHA-256 mismatch. Got: ' + $hash)
    }

    Write-Verbose ('Samsung USB driver joined successfully: ' + $output)
    $output
}

<#
.SYNOPSIS
Installs a specific USB driver.
.PARAMETER DriverId
The driver ID to install (samsung-usb, qualcomm-usb, spd-usb, mediatek-vcom, usbdk).
.PARAMETER EnginesRoot
Path to the engines folder.
#>
function Install-TabletDriver {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateSet('samsung-usb','qualcomm-usb','spd-usb','mediatek-vcom','usbdk')]
        [string]$DriverId,
        [Parameter(Mandatory)][string]$EnginesRoot
    )

    if (!(Test-AdminPrivileges)) {
        throw 'Administrator privileges required to install drivers. Run PowerShell as Administrator.'
    }

    $started = Get-Date

    try {
        switch ($DriverId) {
            'samsung-usb' {
                $installer = Join-SamsungUsbDriver -EnginesRoot $EnginesRoot
                # Verify signature
                $sig = Get-TabletInstallerSignature -Path $installer
                Write-Verbose ('Samsung installer signature: ' + $sig.Status)
                $result = Invoke-InstallerProcess -Exe $installer -Arguments @('/S') -TimeoutSeconds 120
            }
            'qualcomm-usb' {
                $exe = Join-Path $EnginesRoot 'qcom_usb_kernel_drivers_x64.exe'
                if (!(Test-Path -LiteralPath $exe)) { throw ('File missing: ' + $exe) }
                $result = Invoke-InstallerProcess -Exe $exe -TimeoutSeconds 120
            }
            'spd-usb' {
                # SPD drivers come as ZIP; need to extract and run dpinst
                $zip = Join-Path $EnginesRoot 'SPD_Driver_R4.24.2705.zip'
                if (!(Test-Path -LiteralPath $zip)) { throw ('File missing: ' + $zip) }
                $extractDir = Join-Path $env:TEMP 'SPD_Driver_Install'
                if (Test-Path $extractDir) { Remove-Item -Recurse -Force $extractDir }
                Expand-Archive -LiteralPath $zip -DestinationPath $extractDir -Force
                # Look for dpinst64.exe or setup
                $dpinst = Get-ChildItem -Path $extractDir -Recurse -Filter 'dpinst64.exe' -File -ErrorAction SilentlyContinue | Select-Object -First 1
                if (!$dpinst) {
                    $dpinst = Get-ChildItem -Path $extractDir -Recurse -Filter 'DPInst.exe' -File -ErrorAction SilentlyContinue | Select-Object -First 1
                }
                if (!$dpinst) { throw 'No dpinst installer found in SPD driver package. Manual installation may be required.' }
                $result = Invoke-InstallerProcess -Exe $dpinst.FullName -Arguments @('/S') -TimeoutSeconds 120 -WorkingDirectory $dpinst.DirectoryName
            }
            'mediatek-vcom' {
                # MediaTek VCOM drivers come as RAR; need 7za to extract
                $rar = Join-Path $EnginesRoot 'MediaTek_USB_VCOM_drivers.rar'
                if (!(Test-Path -LiteralPath $rar)) { throw ('File missing: ' + $rar) }
                $sevenZa = Join-Path $EnginesRoot '7za\7za.exe'
                if (!(Test-Path -LiteralPath $sevenZa)) { throw '7za.exe required to extract RAR. Extract 7z2408-extra.7z first.' }
                $extractDir = Join-Path $env:TEMP 'MTK_VCOM_Install'
                if (Test-Path $extractDir) { Remove-Item -Recurse -Force $extractDir }
                $extResult = Invoke-InstallerProcess -Exe $sevenZa -Arguments @('x', '-y', "-o$extractDir", $rar) -TimeoutSeconds 60
                if ($extResult.ExitCode -ne 0) { throw 'Failed to extract MediaTek VCOM drivers.' }
                $installer = Get-ChildItem -Path $extractDir -Recurse -Include '*.exe','*.bat' -File -ErrorAction SilentlyContinue | Select-Object -First 1
                if (!$installer) { throw 'No installer found in MediaTek VCOM package. Manual installation may be required.' }
                $result = Invoke-InstallerProcess -Exe $installer.FullName -TimeoutSeconds 120 -WorkingDirectory $installer.DirectoryName
            }
            'usbdk' {
                $msi = Join-Path $EnginesRoot 'UsbDk_1.0.22_x64.msi'
                if (!(Test-Path -LiteralPath $msi)) { throw ('File missing: ' + $msi) }
                $result = Invoke-InstallerProcess -Exe 'msiexec.exe' -Arguments @('/i', $msi, '/quiet', '/norestart') -TimeoutSeconds 120
            }
        }

        [pscustomobject]@{
            DriverId = $DriverId
            State    = if ($result.ExitCode -eq 0) { 'Installed' } else { 'Failed' }
            ExitCode = $result.ExitCode
            Message  = if ($result.ExitCode -eq 0) { 'Driver installed successfully. Reconnect USB cable.' } else { 'Installation may have failed (exit code ' + $result.ExitCode + '). Check Device Manager.' }
            Started  = $started
            Finished = Get-Date
        }
    } catch {
        [pscustomobject]@{
            DriverId = $DriverId
            State    = 'Failed'
            ExitCode = -1
            Message  = $_.Exception.Message
            Started  = $started
            Finished = Get-Date
        }
    }
}

<#
.SYNOPSIS
Installs all required drivers for a specific tablet model.
#>
function Install-TabletModelDrivers {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateSet('SM-T505','SM-T509','SM-X216')][string]$Model,
        [Parameter(Mandatory)][string]$EnginesRoot
    )

    $modelDrivers = @{
        'SM-T505' = @('samsung-usb', 'qualcomm-usb', 'usbdk')
        'SM-T509' = @('samsung-usb', 'spd-usb')
        'SM-X216' = @('samsung-usb', 'qualcomm-usb', 'usbdk')
    }

    $driverIds = $modelDrivers[$Model]
    if (!$driverIds) { throw ('Unknown model: ' + $Model) }

    $results = @()
    foreach ($id in $driverIds) {
        Write-Verbose ('Installing: ' + $id)
        $results += Install-TabletDriver -DriverId $id -EnginesRoot $EnginesRoot
    }
    $results
}

Export-ModuleMember -Function Get-TabletDriverList, Join-SamsungUsbDriver, Install-TabletDriver, Install-TabletModelDrivers
