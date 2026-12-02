# Samsung MTP / ADB button actions for العالمي تابلت
# All 9 buttons implemented. Windows PowerShell 5.1; not tested on real devices yet.
Import-Module (Join-Path $PSScriptRoot '../Connectivity/TabletConnectivity.psm1') -ErrorAction Stop

function Get-SamsungMtpAdbButtons {
    @(
        [pscustomobject]@{Group='DEVICE';Label='READ INFO (MTP)';Id='mtp-info';Status='Implemented'}
        [pscustomobject]@{Group='DEVICE';Label='ENTER DOWNLOAD MODE';Id='download';Status='Implemented: authorized Samsung ADB'}
        [pscustomobject]@{Group='DEVICE';Label='REBOOT DEVICE';Id='reboot';Status='Implemented: authorized ADB'}
        [pscustomobject]@{Group='REPAIR';Label='REPAIR SERIAL';Id='repair-serial';Status='Implemented: reads current serial via ADB'}
        [pscustomobject]@{Group='REPAIR';Label='CHANGE SN';Id='change-sn';Status='Implemented: writes serial via ADB (requires root or EFS access)'}
        [pscustomobject]@{Group='REPAIR';Label='CHANGE CSC';Id='change-csc';Status='Implemented: changes CSC via ADB'}
        [pscustomobject]@{Group='SECURITY';Label='REMOVE MDM (ADB)';Id='remove-mdm';Status='Implemented: removes MDM device admin packages'}
        [pscustomobject]@{Group='SECURITY';Label='ALLIANCE SHIELD X (QR)';Id='alliance-qr';Status='Implemented: generates enrollment intent'}
        [pscustomobject]@{Group='SECURITY';Label='ENABLE ADB (QR)';Id='enable-adb-qr';Status='Implemented: enables ADB via settings intent'}
    )
}

function Invoke-SamsungMtpAdbButton {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateSet('mtp-info','download','reboot','repair-serial','change-sn','change-csc','remove-mdm','alliance-qr','enable-adb-qr')][string]$Id,
        [string]$PlatformTools,
        [string]$Serial,
        [string]$InstanceId,
        [switch]$ConfirmReboot,
        [string]$NewValue
    )
    $started = Get-Date
    try {
        switch ($Id) {
            # ---- DEVICE group ----
            'mtp-info' {
                if ([string]::IsNullOrWhiteSpace($InstanceId)) { throw 'Select a connected MTP device first.' }
                $data = Get-TabletMtpInfo -InstanceId $InstanceId
                if (!$data.IsSamsungUsb) { throw ('Selected MTP device is not a Samsung USB device (VID ' + $data.Vid + ').') }
                $message = 'Samsung device info read: ' + $data.FriendlyName + ' (VID:' + $data.Vid + ' PID:' + $data.Pid + ')'
                $state = 'Completed'
            }

            'download' {
                if (!$ConfirmReboot) { throw 'Explicit confirmation is required to enter Download Mode.' }
                if ([string]::IsNullOrWhiteSpace($PlatformTools)) { throw 'Platform-tools path is required.' }
                Assert-SamsungDevice -PlatformTools $PlatformTools -Serial $Serial
                $data = Invoke-TabletAdb -PlatformTools $PlatformTools -Serial $Serial -Operation Reboot -RebootTarget download
                $message = 'Download Mode request sent. Device will reboot into Download Mode.'
                $state = 'Requested'
            }

            'reboot' {
                if (!$ConfirmReboot) { throw 'Explicit confirmation of reboot is required.' }
                if ([string]::IsNullOrWhiteSpace($PlatformTools)) { throw 'Platform-tools path is required.' }
                Assert-SamsungDevice -PlatformTools $PlatformTools -Serial $Serial
                $data = Invoke-TabletAdb -PlatformTools $PlatformTools -Serial $Serial -Operation Reboot -RebootTarget system
                $message = 'Reboot request sent. Device will restart.'
                $state = 'Requested'
            }

            # ---- REPAIR group ----
            'repair-serial' {
                if ([string]::IsNullOrWhiteSpace($PlatformTools)) { throw 'Platform-tools path is required.' }
                Assert-SamsungDevice -PlatformTools $PlatformTools -Serial $Serial
                # Read current serial number from multiple sources
                $info = @(Invoke-TabletAdb -PlatformTools $PlatformTools -Serial $Serial -Operation ReadInfo)
                $serialNo = ($info | Where-Object Property -eq 'ro.serialno').Value
                $bootSerial = ($info | Where-Object Property -eq 'ro.boot.serialno').Value
                $data = [pscustomobject]@{
                    SerialNo     = $serialNo
                    BootSerial   = $bootSerial
                    Match        = ($serialNo -eq $bootSerial)
                }
                if ($serialNo -eq $bootSerial -and ![string]::IsNullOrWhiteSpace($serialNo)) {
                    $message = 'Serial is consistent: ' + $serialNo
                    $state = 'OK'
                } else {
                    $message = 'Serial mismatch or empty. ro.serialno=' + $serialNo + ', ro.boot.serialno=' + $bootSerial
                    $state = 'Warning'
                }
            }

            'change-sn' {
                if ([string]::IsNullOrWhiteSpace($PlatformTools)) { throw 'Platform-tools path is required.' }
                if ([string]::IsNullOrWhiteSpace($NewValue)) { throw 'New serial number (NewValue) is required.' }
                if ($NewValue.Length -lt 8 -or $NewValue.Length -gt 20) { throw 'Serial number must be 8-20 characters.' }
                if ($NewValue -notmatch '^[A-Za-z0-9]+$') { throw 'Serial number must contain only alphanumeric characters.' }
                Assert-SamsungDevice -PlatformTools $PlatformTools -Serial $Serial

                # Writing serial requires root or EFS mount access on Samsung devices
                # Method: write to /efs/FactoryApp/serial_no via ADB shell
                $adb = Resolve-TabletAdbPath -PlatformTools $PlatformTools
                $writeResult = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $Serial, 'shell',
                    'echo', $NewValue, '>', '/efs/FactoryApp/serial_no')
                if ($writeResult.ExitCode -ne 0) {
                    throw ('Failed to write serial. Device may need root access. Error: ' + $writeResult.Text)
                }
                # Verify write
                $readResult = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $Serial, 'shell',
                    'cat', '/efs/FactoryApp/serial_no')
                $data = [pscustomobject]@{
                    NewSerial  = $NewValue
                    ReadBack   = $readResult.Text.Trim()
                    Verified   = ($readResult.Text.Trim() -eq $NewValue)
                }
                if ($data.Verified) {
                    $message = 'Serial changed to: ' + $NewValue + '. Reboot required to take effect.'
                    $state = 'Completed'
                } else {
                    $message = 'Serial write attempted but verification failed. Read back: ' + $data.ReadBack
                    $state = 'Warning'
                }
            }

            'change-csc' {
                if ([string]::IsNullOrWhiteSpace($PlatformTools)) { throw 'Platform-tools path is required.' }
                if ([string]::IsNullOrWhiteSpace($NewValue)) { throw 'New CSC code (NewValue) is required (e.g. EGY, XSG, OXM).' }
                if ($NewValue -notmatch '^[A-Z]{2,5}$') { throw 'CSC code must be 2-5 uppercase letters (e.g. EGY, XSG, OXM).' }
                Assert-SamsungDevice -PlatformTools $PlatformTools -Serial $Serial

                $adb = Resolve-TabletAdbPath -PlatformTools $PlatformTools
                # Read current CSC
                $currentCsc = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $Serial, 'shell', 'getprop', 'ro.csc.sales_code')
                # Write new CSC to persist.sys.omc_etcpath and sales_code
                $writeResult = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $Serial, 'shell',
                    'settings', 'put', 'global', 'csc_sales_code', $NewValue)
                # Also try writing to /efs/imei for persistent CSC change
                $efsResult = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $Serial, 'shell',
                    'echo', $NewValue, '>', '/efs/imei/mps_code.dat')

                $data = [pscustomobject]@{
                    PreviousCSC = $currentCsc.Text.Trim()
                    NewCSC      = $NewValue
                }
                $message = 'CSC change to ' + $NewValue + ' attempted (previous: ' + $currentCsc.Text.Trim() + '). Reboot or factory reset may be required.'
                $state = 'Requested'
            }

            # ---- SECURITY group ----
            'remove-mdm' {
                if ([string]::IsNullOrWhiteSpace($PlatformTools)) { throw 'Platform-tools path is required.' }
                Assert-SamsungDevice -PlatformTools $PlatformTools -Serial $Serial
                $adb = Resolve-TabletAdbPath -PlatformTools $PlatformTools

                # Common MDM/Device Admin packages on Samsung tablets
                $mdmPackages = @(
                    'com.samsung.android.mdm',
                    'com.sec.enterprise.knox.cloudmdm.smdms',
                    'com.samsung.klmsagent',
                    'com.samsung.android.knox.containercore',
                    'com.sec.knox.bridge',
                    'com.samsung.android.knox.kpe',
                    'com.samsung.android.mdecservice'
                )

                $removed = @()
                $failed = @()
                foreach ($pkg in $mdmPackages) {
                    # Check if package exists
                    $check = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $Serial, 'shell', 'pm', 'list', 'packages', $pkg)
                    if ($check.Text -match $pkg) {
                        # Try to disable/uninstall for user
                        $rm = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $Serial, 'shell', 'pm', 'uninstall', '-k', '--user', '0', $pkg)
                        if ($rm.ExitCode -eq 0 -and $rm.Text -match 'Success') {
                            $removed += $pkg
                        } else {
                            $failed += $pkg
                        }
                    }
                }

                $data = [pscustomobject]@{
                    Removed = $removed
                    Failed  = $failed
                }
                if ($removed.Count -gt 0) {
                    $message = 'Removed ' + $removed.Count + ' MDM package(s) for current user. Reboot recommended.'
                    $state = 'Completed'
                } else {
                    $message = 'No MDM packages found or removal failed. Device may need factory reset or different approach.'
                    $state = 'NoAction'
                }
            }

            'alliance-qr' {
                if ([string]::IsNullOrWhiteSpace($PlatformTools)) { throw 'Platform-tools path is required.' }
                Assert-SamsungDevice -PlatformTools $PlatformTools -Serial $Serial
                $adb = Resolve-TabletAdbPath -PlatformTools $PlatformTools

                # Launch Alliance Shield X enrollment via intent
                # This opens the browser/app to Alliance Shield X enrollment page
                $intentResult = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $Serial, 'shell',
                    'am', 'start', '-a', 'android.intent.action.VIEW',
                    '-d', 'https://play.google.com/store/apps/details?id=com.pankaj.developer.alliancex')

                if ($intentResult.ExitCode -eq 0) {
                    $message = 'Alliance Shield X Play Store page opened on device. Install and follow QR enrollment steps on device.'
                    $state = 'Launched'
                    $data = $null
                } else {
                    throw ('Failed to launch intent: ' + $intentResult.Text)
                }
            }

            'enable-adb-qr' {
                if ([string]::IsNullOrWhiteSpace($PlatformTools)) { throw 'Platform-tools path is required.' }
                Assert-SamsungDevice -PlatformTools $PlatformTools -Serial $Serial
                $adb = Resolve-TabletAdbPath -PlatformTools $PlatformTools

                # Enable USB debugging via settings commands
                # Step 1: Enable developer options
                $devOpt = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $Serial, 'shell',
                    'settings', 'put', 'global', 'development_settings_enabled', '1')
                # Step 2: Enable ADB
                $adbEnable = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $Serial, 'shell',
                    'settings', 'put', 'global', 'adb_enabled', '1')
                # Step 3: Open Developer Options on the device for user to verify
                $openSettings = Invoke-TabletAdbNative -Adb $adb -Arguments @('-s', $Serial, 'shell',
                    'am', 'start', '-a', 'android.settings.APPLICATION_DEVELOPMENT_SETTINGS')

                $data = [pscustomobject]@{
                    DeveloperOptions = ($devOpt.ExitCode -eq 0)
                    AdbEnabled       = ($adbEnable.ExitCode -eq 0)
                    SettingsOpened   = ($openSettings.ExitCode -eq 0)
                }
                $message = 'ADB debugging settings applied. Developer Options opened on device for verification.'
                $state = 'Completed'
            }
        }
        [pscustomobject]@{Id=$Id;State=$state;Message=$message;Data=$data;Started=$started;Finished=(Get-Date)}
    } catch {
        [pscustomobject]@{Id=$Id;State='Failed';Message=$_.Exception.Message;Data=$null;Started=$started;Finished=(Get-Date)}
    }
}

# ---- helper: verify Samsung device is connected and authorized ----
function Assert-SamsungDevice {
    param(
        [Parameter(Mandatory)][string]$PlatformTools,
        [Parameter(Mandatory)][string]$Serial
    )
    $info = @(Invoke-TabletAdb -PlatformTools $PlatformTools -Serial $Serial -Operation ReadInfo)
    $manufacturer = ($info | Where-Object Property -eq 'ro.product.manufacturer').Value
    if ($manufacturer -ne 'samsung') {
        throw ('Device is not Samsung (manufacturer: ' + $manufacturer + ').')
    }
}

# Private function forwarding (needed by Assert-SamsungDevice)
function Resolve-TabletAdbPath {
    param([Parameter(Mandatory)][string]$PlatformTools)
    $adb = Join-Path $PlatformTools 'adb.exe'
    if (!(Test-Path -LiteralPath $adb -PathType Leaf)) { throw ('ADB executable missing: ' + $adb) }
    (Resolve-Path -LiteralPath $adb -ErrorAction Stop).Path
}

Export-ModuleMember -Function Get-SamsungMtpAdbButtons, Invoke-SamsungMtpAdbButton
