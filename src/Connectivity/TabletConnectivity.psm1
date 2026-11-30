# Windows connectivity source module; not built or tested.
# Requires Windows PowerShell 5.1 and an explicitly extracted official platform-tools folder.
function Get-TabletConnection {
    [CmdletBinding()]
    param()
    Get-PnpDevice -PresentOnly -ErrorAction Stop | Where-Object {
        $_.InstanceId -match '^(USB|USBSTOR)\\' -or $_.Class -in @('WPD','Ports','USB')
    } | Select-Object Class,FriendlyName,InstanceId,Status
}
function Get-TabletMtp {
    [CmdletBinding()]
    param()
    Get-PnpDevice -PresentOnly -Class WPD -ErrorAction Stop |
        Select-Object FriendlyName,InstanceId,Status
}
function Get-TabletCom {
    [CmdletBinding()]
    param()
    Get-CimInstance Win32_SerialPort -ErrorAction Stop |
        Select-Object DeviceID,Name,PNPDeviceID,Status
}
function Invoke-TabletAdb {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$PlatformTools,
        [Parameter(Mandatory)][ValidateSet('Detect','ReadInfo','Reboot')][string]$Operation,
        [string]$Serial
    )
    $adb = Join-Path $PlatformTools 'adb.exe'
    if (!(Test-Path -LiteralPath $adb -PathType Leaf)) { throw 'ADB executable missing' }
    $adb = (Resolve-Path -LiteralPath $adb -ErrorAction Stop).Path
    $lines = & $adb devices -l 2>&1
    if ($LASTEXITCODE -ne 0) { throw ('ADB discovery failed: ' + ($lines -join ' ')) }
    if ($Operation -eq 'Detect') { return $lines }
    if ([string]::IsNullOrWhiteSpace($Serial) -or $Serial -notmatch '^[A-Za-z0-9_.:\[\]-]+$') { throw 'Select a valid device serial first' }
    $authorized = $lines | Where-Object { "$_" -match ('^' + [regex]::Escape($Serial) + '\s+device(?:\s|$)') }
    if (!$authorized) { throw 'Selected device is absent, offline or unauthorized' }
    if ($Operation -eq 'ReadInfo') {
        foreach ($key in @('ro.product.model','ro.product.manufacturer','ro.build.version.release','ro.build.version.security_patch')) {
            $value = & $adb -s $Serial shell getprop $key 2>&1
            if ($LASTEXITCODE -ne 0) { throw ('Read failed: ' + $key + ': ' + ($value -join ' ')) }
            [pscustomobject]@{Property=$key;Value=($value -join ' ').Trim()}
        }
    } elseif ($Operation -eq 'Reboot') {
        $result = & $adb -s $Serial reboot 2>&1
        if ($LASTEXITCODE -ne 0) { throw ('Reboot failed: ' + ($result -join ' ')) }
        'Reboot requested; reconnect verification pending.'
    }
}
function Get-TabletDriverInventory {
    [CmdletBinding()]
    param()
    Get-CimInstance Win32_PnPSignedDriver -ErrorAction Stop |
        Where-Object { $_.DeviceClass -in @('USB','WPD','PORTS','ANDROIDUSBDEVICECLASS') } |
        Select-Object DeviceName,DriverProviderName,DriverVersion,InfName,IsSigned
}
function Get-TabletInstallerSignature {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path)
    Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction Stop |
        Select-Object Path,Status,StatusMessage,SignerCertificate
}
Export-ModuleMember -Function Get-TabletConnection,Get-TabletMtp,Get-TabletCom,Invoke-TabletAdb,Get-TabletDriverInventory,Get-TabletInstallerSignature
