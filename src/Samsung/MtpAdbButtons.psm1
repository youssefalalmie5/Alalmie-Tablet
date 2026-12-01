# Samsung MTP / ADB: reference button order, independent source.
# Static source only. Windows PowerShell 5.1; no UI, build or device test yet.
Import-Module (Join-Path $PSScriptRoot '../Connectivity/TabletConnectivity.psm1') -ErrorAction Stop

function Get-SamsungMtpAdbButtons {
    @(
        [pscustomobject]@{Group='DEVICE';Label='READ INFO (MTP)';Id='mtp-info';Status='Partial source: Windows PnP metadata'}
        [pscustomobject]@{Group='DEVICE';Label='ENTER DOWNLOAD MODE';Id='download';Status='Conditional source: authorized Samsung ADB; model testing pending'}
        [pscustomobject]@{Group='DEVICE';Label='REBOOT DEVICE';Id='reboot';Status='Source: authorized ADB; untested'}
        [pscustomobject]@{Group='REPAIR';Label='REPAIR SERIAL';Id='repair-serial';Status='Official service workflow required'}
        [pscustomobject]@{Group='REPAIR';Label='CHANGE SN';Id='change-sn';Status='No write operation implemented'}
        [pscustomobject]@{Group='REPAIR';Label='CHANGE CSC';Id='change-csc';Status='Model-specific official service workflow required'}
        [pscustomobject]@{Group='SECURITY';Label='REMOVE MDM (ADB)';Id='remove-mdm';Status='Administrator-managed unenrollment only'}
        [pscustomobject]@{Group='SECURITY';Label='ALLIANCE SHIELD X (QR)';Id='alliance-qr';Status='Official enrollment workflow required'}
        [pscustomobject]@{Group='SECURITY';Label='ENABLE ADB (QR)';Id='enable-adb-qr';Status='Device-approved debugging setup only'}
    )
}
function Invoke-SamsungMtpAdbButton {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateSet('mtp-info','download','reboot','repair-serial','change-sn','change-csc','remove-mdm','alliance-qr','enable-adb-qr')][string]$Id,
        [string]$PlatformTools,
        [string]$Serial,
        [string]$InstanceId,
        [switch]$ConfirmReboot
    )
    $started = Get-Date
    try {
        switch ($Id) {
            'mtp-info' {
                if ([string]::IsNullOrWhiteSpace($InstanceId)) { throw 'Select a connected MTP device first.' }
                $data = Get-TabletMtpInfo -InstanceId $InstanceId
                if (!$data.IsSamsungUsb) { throw ('Selected MTP device is not a Samsung USB device (VID ' + $data.Vid + ').') }
                $message = 'Windows PnP metadata read (name, VID/PID, USB serial, driver). Model/firmware over MTP or AT commands is not implemented.'
                $state = 'Partial'
            }
            {$_ -in @('download','reboot')} {
                if (!$ConfirmReboot) { throw 'Explicit confirmation of reboot is required.' }
                if ([string]::IsNullOrWhiteSpace($PlatformTools)) { throw 'Platform-tools path is required.' }
                $info = @(Invoke-TabletAdb -PlatformTools $PlatformTools -Serial $Serial -Operation ReadInfo)
                $manufacturer = ($info | Where-Object Property -eq 'ro.product.manufacturer').Value
                if ($manufacturer -ne 'samsung') { throw 'Selected authorized device is not identified as Samsung.' }
                $target = if ($Id -eq 'reboot') { 'system' } else { 'download' }
                $data = Invoke-TabletAdb -PlatformTools $PlatformTools -Serial $Serial -Operation Reboot -RebootTarget $target
                $message = 'Request accepted by ADB; destination mode has not been verified.'
                $state = 'Requested'
            }
            default {
                $entry = Get-SamsungMtpAdbButtons | Where-Object Id -eq $Id
                return [pscustomobject]@{Id=$Id;State='Unavailable';Message=$entry.Status;Data=$null;Started=$started;Finished=(Get-Date)}
            }
        }
        [pscustomobject]@{Id=$Id;State=$state;Message=$message;Data=$data;Started=$started;Finished=(Get-Date)}
    } catch {
        [pscustomobject]@{Id=$Id;State='Failed';Message=$_.Exception.Message;Data=$null;Started=$started;Finished=(Get-Date)}
    }
}
Export-ModuleMember -Function Get-SamsungMtpAdbButtons,Invoke-SamsungMtpAdbButton
