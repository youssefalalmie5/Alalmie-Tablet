# Windows connectivity source module; not tested on real devices yet.
# Requires Windows PowerShell 5.1 and an explicitly extracted official platform-tools folder.

# ---------------------------------------------------------------- helpers (private)

function Resolve-TabletAdbPath {
    param([Parameter(Mandatory)][string]$PlatformTools)
    if ([string]::IsNullOrWhiteSpace($PlatformTools)) { throw 'Platform-tools path is required.' }
    $adb = Join-Path $PlatformTools 'adb.exe'
    if (!(Test-Path -LiteralPath $adb -PathType Leaf)) { throw ('ADB executable missing: ' + $adb) }
    (Resolve-Path -LiteralPath $adb -ErrorAction Stop).Path
}

# Runs adb and always returns plain strings plus the exit code.
# In Windows PowerShell 5.1, "2>&1" turns adb stderr lines (for example
# "* daemon not running; starting now") into ErrorRecords, which throw when the
# caller uses $ErrorActionPreference = 'Stop'. This wrapper isolates that.
function Invoke-TabletAdbNative {
    param(
        [Parameter(Mandatory)][string]$Adb,
        [Parameter(Mandatory)][string[]]$Arguments
    )
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $output = @(& $Adb @Arguments 2>&1 | ForEach-Object { "$_" })
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $previous
    }
    [pscustomobject]@{ ExitCode = $code; Output = $output; Text = ($output -join ' ').Trim() }
}

function Assert-TabletSerial {
    param([string]$Serial)
    if ([string]::IsNullOrWhiteSpace($Serial) -or $Serial -notmatch '^[A-Za-z0-9_.:\[\]-]+$') {
        throw 'Select a valid device serial first.'
    }
}

function ConvertFrom-TabletAdbDeviceList {
    param([string[]]$Lines)
    foreach ($line in $Lines) {
        $text = "$line".Trim()
        if ($text -eq '' -or $text -like 'List of devices*' -or $text.StartsWith('*') -or $text.StartsWith('adb ')) { continue }
        # Use a positive -match and copy the groups: -notmatch does not fill
        # $Matches, and the inner key:value matches overwrite it.
        if (!($text -match '^(?<serial>\S+)\s+(?<state>no permissions|\S+)(?<rest>.*)$')) { continue }
        $serial = $Matches['serial']; $state = $Matches['state']; $rest = $Matches['rest']
        $details = @{}
        foreach ($pair in ($rest.Trim() -split '\s+')) {
            if ($pair -match '^(?<k>[A-Za-z_]+):(?<v>.*)$') { $details[$Matches['k']] = $Matches['v'] }
        }
        [pscustomobject]@{
            Serial  = $serial
            State   = $state
            Model   = $details['model']
            Product = $details['product']
            Device  = $details['device']
            Usb     = $details['usb']
        }
    }
}

function Get-TabletPnpProperty {
    param([string]$InstanceId, [string]$KeyName)
    try {
        $value = (Get-PnpDeviceProperty -InstanceId $InstanceId -KeyName $KeyName -ErrorAction Stop).Data
        if ($value -is [array]) { return ($value -join '; ') }
        return $value
    } catch {
        return $null
    }
}

function Get-TabletUsbIds {
    param([string]$InstanceId)
    $vid = $null; $tabletPid = $null; $usbSerial = $null
    if ($InstanceId -match 'VID_(?<vid>[0-9A-Fa-f]{4})') { $vid = $Matches['vid'].ToUpper() }
    if ($InstanceId -match 'PID_(?<pid>[0-9A-Fa-f]{4})') { $tabletPid = $Matches['pid'].ToUpper() }
    # USB instance IDs end with the device serial when the device reports one;
    # Windows-generated IDs contain '&' and are not real serials.
    $last = ($InstanceId -split '\\')[-1]
    if ($InstanceId -match '^USB\\' -and $last -and $last -notmatch '&') { $usbSerial = $last }
    [pscustomobject]@{ Vid = $vid; Pid = $tabletPid; UsbSerial = $usbSerial }
}

# ---------------------------------------------------------------- public

function Get-TabletConnection {
    [CmdletBinding()]
    param()
    Get-PnpDevice -PresentOnly -ErrorAction Stop | Where-Object {
        $_.InstanceId -match '^(USB|USBSTOR)\\' -or
        $_.Class -in @('WPD', 'Ports', 'USB', 'Modem', 'AndroidUsbDeviceClass')
    } | ForEach-Object {
        $ids = Get-TabletUsbIds -InstanceId $_.InstanceId
        [pscustomobject]@{
            Class        = $_.Class
            FriendlyName = $_.FriendlyName
            Vid          = $ids.Vid
            Pid          = $ids.Pid
            InstanceId   = $_.InstanceId
            Status       = $_.Status
        }
    }
}

function Get-TabletMtp {
    [CmdletBinding()]
    param()
    # Filter instead of "-Class WPD": Get-PnpDevice raises an error when a
    # class filter matches nothing, which made this fail with no device connected.
    Get-PnpDevice -PresentOnly -ErrorAction Stop |
        Where-Object { $_.Class -eq 'WPD' } |
        Select-Object FriendlyName, InstanceId, Status
}

function Get-TabletMtpInfo {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$InstanceId)
    $devices = @(Get-TabletMtp | Where-Object { $_.InstanceId -eq $InstanceId })
    if ($devices.Count -ne 1) { throw 'Selected MTP device is not present or is ambiguous.' }
    $device = $devices[0]
    $ids = Get-TabletUsbIds -InstanceId $InstanceId
    [pscustomobject]@{
        FriendlyName   = $device.FriendlyName
        Manufacturer   = Get-TabletPnpProperty -InstanceId $InstanceId -KeyName 'DEVPKEY_Device_Manufacturer'
        Vid            = $ids.Vid
        Pid            = $ids.Pid
        UsbSerial      = $ids.UsbSerial
        IsSamsungUsb   = ($ids.Vid -eq '04E8')
        DriverProvider = Get-TabletPnpProperty -InstanceId $InstanceId -KeyName 'DEVPKEY_Device_DriverProvider'
        DriverVersion  = Get-TabletPnpProperty -InstanceId $InstanceId -KeyName 'DEVPKEY_Device_DriverVersion'
        HardwareIds    = Get-TabletPnpProperty -InstanceId $InstanceId -KeyName 'DEVPKEY_Device_HardwareIds'
        Status         = $device.Status
        InstanceId     = $InstanceId
    }
}

function Get-TabletCom {
    [CmdletBinding()]
    param()
    # Win32_SerialPort misses many USB virtual COM ports (Samsung modem,
    # Qualcomm 9008, MediaTek/SPD preloader ports). Read Ports and Modem
    # devices from PnP and take the COM name from the registry or the name.
    Get-PnpDevice -PresentOnly -ErrorAction Stop |
        Where-Object { $_.Class -in @('Ports', 'Modem') } |
        ForEach-Object {
            $port = $null
            $key = 'HKLM:\SYSTEM\CurrentControlSet\Enum\' + $_.InstanceId + '\Device Parameters'
            try { $port = (Get-ItemProperty -LiteralPath $key -Name PortName -ErrorAction Stop).PortName } catch { }
            if (!$port -and "$($_.FriendlyName)" -match '\((?<com>COM\d+)\)') { $port = $Matches['com'] }
            $ids = Get-TabletUsbIds -InstanceId $_.InstanceId
            [pscustomobject]@{
                Port         = $port
                Class        = $_.Class
                FriendlyName = $_.FriendlyName
                Vid          = $ids.Vid
                Pid          = $ids.Pid
                InstanceId   = $_.InstanceId
                Status       = $_.Status
            }
        }
}

function Invoke-TabletAdb {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$PlatformTools,
        [Parameter(Mandatory)][ValidateSet('Detect', 'ReadInfo', 'Reboot')][string]$Operation,
        [string]$Serial,
        [ValidateSet('system', 'download', 'recovery', 'bootloader')][string]$RebootTarget = 'system'
    )
    $adb = Resolve-TabletAdbPath -PlatformTools $PlatformTools
    $list = Invoke-TabletAdbNative -Adb $adb -Arguments @('devices', '-l')
    if ($list.ExitCode -ne 0) { throw ('ADB discovery failed: ' + $list.Text) }
    $devices = @(ConvertFrom-TabletAdbDeviceList -Lines $list.Output)
    if ($Operation -eq 'Detect') { return $devices }

    Assert-TabletSerial -Serial $Serial
    $selected = @($devices | Where-Object { $_.Serial -eq $Serial })
    if ($selected.Count -eq 0) { throw 'Selected device is not connected.' }
    switch ($selected[0].State) {
        'device'       { }
        'unauthorized' { throw 'Device is unauthorized: accept the USB debugging prompt on the tablet.' }
        'offline'      { throw 'Device is offline: reconnect the cable or restart ADB.' }
        default        { throw ('Device is not ready for ADB commands (state: ' + $selected[0].State + ').') }
    }

    if ($Operation -eq 'ReadInfo') {
        $props = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $Serial, 'shell', 'getprop')
        if ($props.ExitCode -ne 0) { throw ('Read failed: ' + $props.Text) }
        $all = @{}
        foreach ($line in $props.Output) {
            if ($line -match '^\[(?<k>[^\]]+)\]:\s*\[(?<v>.*)\]\s*$') { $all[$Matches['k']] = $Matches['v'] }
        }
        $keys = @(
            'ro.product.model', 'ro.product.manufacturer', 'ro.build.version.release', 'ro.build.version.security_patch',
            'ro.product.device', 'ro.product.name', 'ro.serialno', 'ro.boot.serialno',
            'ro.build.display.id', 'ro.build.PDA', 'ro.boot.bootloader', 'ro.csc.sales_code', 'ro.build.version.sdk'
        )
        foreach ($key in $keys) {
            [pscustomobject]@{ Property = $key; Value = "$($all[$key])".Trim() }
        }
        return
    }

    # Reboot
    $arguments = @('-s', $Serial, 'reboot')
    if ($RebootTarget -ne 'system') { $arguments += $RebootTarget }
    $result = Invoke-TabletAdbNative -Adb $adb -Arguments $arguments
    if ($result.ExitCode -ne 0) { throw ('Reboot (' + $RebootTarget + ') failed: ' + $result.Text) }
    'Reboot (' + $RebootTarget + ') requested; reconnect verification pending.'
}

function Get-TabletDriverInventory {
    [CmdletBinding()]
    param()
    Get-CimInstance Win32_PnPSignedDriver -ErrorAction Stop |
        Where-Object { $_.DeviceClass -in @('USB', 'WPD', 'PORTS', 'MODEM', 'ANDROIDUSBDEVICECLASS') } |
        Select-Object DeviceName, DeviceClass, DriverProviderName, DriverVersion, InfName, IsSigned
}

function Get-TabletInstallerSignature {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path)
    Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction Stop |
        Select-Object Path, Status, StatusMessage, SignerCertificate
}

Export-ModuleMember -Function Get-TabletConnection, Get-TabletMtp, Get-TabletMtpInfo, Get-TabletCom, Invoke-TabletAdb, Get-TabletDriverInventory, Get-TabletInstallerSignature
