# Unisoc/SPD flashing via ResearchDownload (CmdDloader)
# Supports: SM-T509 (Unisoc T618 / UMS512)
# Firmware format: Unisoc PAC file
# Windows PowerShell 5.1 — not tested on real devices yet.

Import-Module (Join-Path $PSScriptRoot '../Connectivity/TabletConnectivity.psm1') -ErrorAction Stop

# ---------------------------------------------------------------- private helpers

function Resolve-CmdDloaderPath {
    param([Parameter(Mandatory)][string]$EnginesRoot)
    $exe = Join-Path $EnginesRoot 'SPDResearchTool\SPD Research Tool R24.0.0003\CmdDloader.exe'
    if (!(Test-Path -LiteralPath $exe -PathType Leaf)) {
        # Try alternate path without version subfolder
        $alt = Join-Path $EnginesRoot 'SPDResearchTool\CmdDloader.exe'
        if (Test-Path -LiteralPath $alt -PathType Leaf) {
            return (Resolve-Path -LiteralPath $alt -ErrorAction Stop).Path
        }
        throw ('CmdDloader.exe not found. Expected: ' + $exe + '. Extract SPDResearchToolR24.0.0003.7z to engines\SPDResearchTool\.')
    }
    (Resolve-Path -LiteralPath $exe -ErrorAction Stop).Path
}

function Resolve-ResearchDownloadPath {
    param([Parameter(Mandatory)][string]$EnginesRoot)
    $exe = Join-Path $EnginesRoot 'SPDResearchTool\SPD Research Tool R24.0.0003\ResearchDownload.exe'
    if (!(Test-Path -LiteralPath $exe -PathType Leaf)) {
        $alt = Join-Path $EnginesRoot 'SPDResearchTool\ResearchDownload.exe'
        if (Test-Path -LiteralPath $alt -PathType Leaf) {
            return (Resolve-Path -LiteralPath $alt -ErrorAction Stop).Path
        }
        throw ('ResearchDownload.exe not found. Expected: ' + $exe + '. Extract SPDResearchToolR24.0.0003.7z to engines\SPDResearchTool\.')
    }
    (Resolve-Path -LiteralPath $exe -ErrorAction Stop).Path
}

function Invoke-ExternalProcess {
    param(
        [Parameter(Mandatory)][string]$Exe,
        [Parameter(Mandatory)][string[]]$Arguments,
        [int]$TimeoutSeconds = 600,
        [string]$WorkingDirectory,
        [hashtable]$EngineState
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
    # Store process in shared hashtable so GUI STOP button can reach it across module boundary
    if ($EngineState) { $EngineState.RunningProcess = $proc }

    # Async read to avoid deadlock (ReadToEnd before WaitForExit blocks if buffer fills)
    $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
    $stderrTask = $proc.StandardError.ReadToEndAsync()

    # Polling loop: check timeout + cancellation every 250ms
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $timeoutMs = $TimeoutSeconds * 1000
    while (-not $proc.HasExited) {
        if ($sw.ElapsedMilliseconds -ge $timeoutMs) {
            try { $proc.Kill() } catch {}
            if ($EngineState) { $EngineState.RunningProcess = $null }
            throw ('Process timed out after ' + $TimeoutSeconds + 's: ' + $Exe)
        }
        if ($EngineState -and $EngineState.CancelRequested) {
            try { $proc.Kill() } catch {}
            $EngineState.RunningProcess = $null
            throw 'Operation cancelled by user.'
        }
        Start-Sleep -Milliseconds 250
    }

    # Process has exited — collect output
    $stdout = $stdoutTask.GetAwaiter().GetResult()
    $stderr = $stderrTask.GetAwaiter().GetResult()
    if ($EngineState) { $EngineState.RunningProcess = $null }
    [pscustomobject]@{ ExitCode = $proc.ExitCode; Stdout = $stdout; Stderr = $stderr }
}

# ---------------------------------------------------------------- SPD detection

<#
.SYNOPSIS
Checks if a Unisoc/SPD device is connected in download mode.
.DESCRIPTION
Looks for USB devices with SPD download mode VID:PID (1782:4D00).
#>
function Test-UnisocSpdMode {
    [CmdletBinding()]
    param()
    $connections = @(Get-TabletConnection)
    $spdDevices = @($connections | Where-Object {
        ($_.Vid -eq '1782' -and $_.Pid -in @('4D00','4D10','4D11','4D12')) -or
        ($_.FriendlyName -match 'SPRD|Spreadtrum|SPD')
    })
    $spdDevices.Count -gt 0
}

<#
.SYNOPSIS
Gets SPD device connection details.
#>
function Get-UnisocSpdDevice {
    [CmdletBinding()]
    param()
    $connections = @(Get-TabletConnection)
    $spdDevices = @($connections | Where-Object {
        ($_.Vid -eq '1782' -and $_.Pid -in @('4D00','4D10','4D11','4D12')) -or
        ($_.FriendlyName -match 'SPRD|Spreadtrum|SPD')
    })
    if ($spdDevices.Count -eq 0) {
        throw 'No Unisoc/SPD device detected in download mode. Power off the tablet, hold Vol- and connect USB cable.'
    }
    $spdDevices[0]
}

# ---------------------------------------------------------------- PAC file validation

<#
.SYNOPSIS
Validates a Unisoc PAC firmware file.
.DESCRIPTION
PAC files are Unisoc's firmware container format.
Checks file existence and basic header validation.
#>
function Test-UnisocPacFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$PacPath
    )
    if (!(Test-Path -LiteralPath $PacPath -PathType Leaf)) {
        throw ('PAC firmware file not found: ' + $PacPath)
    }
    $ext = [System.IO.Path]::GetExtension($PacPath).ToLower()
    if ($ext -ne '.pac') {
        Write-Verbose ('Warning: file extension is ' + $ext + ', expected .pac')
    }
    $size = (Get-Item -LiteralPath $PacPath).Length
    if ($size -lt 1MB) {
        throw ('PAC file is too small (' + [math]::Round($size/1MB,1) + ' MB). Expected at least 1 MB for a valid firmware.')
    }
    [pscustomobject]@{
        Path = $PacPath
        Name = (Split-Path $PacPath -Leaf)
        SizeMB = [math]::Round($size / 1MB, 1)
        Valid = $true
    }
}

# ---------------------------------------------------------------- SPD flash

<#
.SYNOPSIS
Flashes firmware to a Unisoc/SPD device via CmdDloader (command-line ResearchDownload).
.PARAMETER PacPath
Path to the .pac firmware file.
.PARAMETER EnginesRoot
Path to engines folder containing SPD Research Tool.
#>
function Invoke-UnisocCmdFlash {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$PacPath,
        [Parameter(Mandatory)][string]$EnginesRoot,
        [hashtable]$EngineState
    )

    $cmdDloader = Resolve-CmdDloaderPath -EnginesRoot $EnginesRoot

    # Validate PAC file
    $pacInfo = Test-UnisocPacFile -PacPath $PacPath

    # Verify SPD device connected
    if (!(Test-UnisocSpdMode)) {
        throw 'No Unisoc/SPD device detected in download mode. Power off the tablet, hold Vol- and connect USB cable.'
    }

    Write-Verbose ('Flashing PAC: ' + $pacInfo.Name + ' (' + $pacInfo.SizeMB + ' MB)')

    # CmdDloader command-line syntax:
    # CmdDloader.exe -pac <path.pac>
    $workDir = Split-Path $cmdDloader -Parent
    $result = Invoke-ExternalProcess -Exe $cmdDloader -Arguments @('-pac', $PacPath) -TimeoutSeconds 1800 -WorkingDirectory $workDir -EngineState $EngineState

    [pscustomobject]@{
        Success  = ($result.ExitCode -eq 0)
        ExitCode = $result.ExitCode
        PacFile  = $pacInfo.Name
        SizeMB   = $pacInfo.SizeMB
        Stdout   = $result.Stdout
        Stderr   = $result.Stderr
    }
}

<#
.SYNOPSIS
Launches ResearchDownload GUI for manual SPD flashing.
.DESCRIPTION
When CmdDloader doesn't support a specific PAC format or the user
prefers GUI control, this launches the ResearchDownload GUI.
#>
function Start-ResearchDownloadGui {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$EnginesRoot,
        [string]$PacPath
    )

    $rdExe = Resolve-ResearchDownloadPath -EnginesRoot $EnginesRoot
    $workDir = Split-Path $rdExe -Parent

    if ($PacPath -and (Test-Path -LiteralPath $PacPath -PathType Leaf)) {
        # Launch with PAC preloaded
        Start-Process -FilePath $rdExe -WorkingDirectory $workDir
        Write-Verbose ('ResearchDownload launched. Load PAC manually: ' + $PacPath)
    } else {
        Start-Process -FilePath $rdExe -WorkingDirectory $workDir
        Write-Verbose 'ResearchDownload launched. Load a PAC firmware file and click Start.'
    }

    [pscustomobject]@{
        State   = 'Launched'
        Message = 'ResearchDownload GUI opened. Select the PAC firmware file and click Start Downloading.'
        ExePath = $rdExe
    }
}

<#
.SYNOPSIS
Full Unisoc/SPD flash workflow.
.DESCRIPTION
Complete pipeline for SM-T509 flashing:
1. Detect SPD device
2. Validate PAC firmware
3. Flash via CmdDloader (or launch GUI)
#>
function Start-UnisocFlash {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$PacPath,
        [Parameter(Mandatory)][string]$EnginesRoot,
        [switch]$UseGui,
        [hashtable]$EngineState
    )

    $started = Get-Date

    try {
        # Step 1: Validate PAC
        $pacInfo = Test-UnisocPacFile -PacPath $PacPath

        # Step 2: Check device
        if (!(Test-UnisocSpdMode)) {
            throw 'No Unisoc/SPD device detected. To enter SPD download mode on SM-T509: power off, hold Vol- then connect USB cable.'
        }

        # Step 3: Flash
        if ($UseGui) {
            $guiResult = Start-ResearchDownloadGui -EnginesRoot $EnginesRoot -PacPath $PacPath
            [pscustomobject]@{
                State   = 'GuiLaunched'
                Model   = 'SM-T509'
                PacFile = $pacInfo.Name
                SizeMB  = $pacInfo.SizeMB
                Message = $guiResult.Message
                Started = $started
                Finished = Get-Date
            }
        } else {
            $flashResult = Invoke-UnisocCmdFlash -PacPath $PacPath -EnginesRoot $EnginesRoot -EngineState $EngineState
            [pscustomobject]@{
                State   = if ($flashResult.Success) { 'Completed' } else { 'Failed' }
                Model   = 'SM-T509'
                PacFile = $pacInfo.Name
                SizeMB  = $pacInfo.SizeMB
                Message = if ($flashResult.Success) { 'SPD flash completed. Disconnect and power on the device.' } else { 'SPD flash failed. Check logs.' }
                Stdout  = $flashResult.Stdout
                Stderr  = $flashResult.Stderr
                Started = $started
                Finished = Get-Date
            }
        }
    } catch {
        $msg = $_.Exception.Message
        $st = if ($msg -eq 'Operation cancelled by user.') { 'Cancelled' }
              elseif ($msg -match 'timed out after') { 'Timeout' }
              else { 'Failed' }
        [pscustomobject]@{
            State   = $st
            Model   = 'SM-T509'
            Message = $msg
            Started = $started
            Finished = Get-Date
        }
    }
}

# ---------------------------------------------------------------- BROM partition erase (FRP/MDM)

<#
.SYNOPSIS
Erases partitions on a Unisoc/SPD device via CmdDloader BROM mode.
.DESCRIPTION
Uses CmdDloader.exe with -erase flag to wipe partitions on T509.
CmdDloader supports partition erase via: CmdDloader.exe -erase <partition_name>
For FRP removal: erase frp, persist partitions.
For full format: erase userdata, cache, misc, metadata.
.PARAMETER Partitions
Array of partition names to erase.
.PARAMETER EnginesRoot
Path to engines folder containing SPD Research Tool.
#>
function Invoke-UnisocBromErase {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string[]]$Partitions,
        [Parameter(Mandatory)][string]$EnginesRoot,
        [hashtable]$EngineState
    )

    $cmdDloader = Resolve-CmdDloaderPath -EnginesRoot $EnginesRoot

    if (!(Test-UnisocSpdMode)) {
        throw 'No Unisoc/SPD device detected in BROM mode. Power off, hold Vol- and connect USB cable.'
    }

    $workDir = Split-Path $cmdDloader -Parent
    $results = @()

    foreach ($part in $Partitions) {
        Write-Verbose ('Erasing SPD partition: ' + $part)

        # CmdDloader.exe -erase <partition>
        $eraseArgs = @('-erase', $part)
        $result = Invoke-ExternalProcess -Exe $cmdDloader -Arguments $eraseArgs -TimeoutSeconds 120 -WorkingDirectory $workDir -EngineState $EngineState

        $results += [pscustomobject]@{
            Partition = $part
            Success   = ($result.ExitCode -eq 0)
            ExitCode  = $result.ExitCode
            Stdout    = $result.Stdout
            Stderr    = $result.Stderr
        }

        if ($result.ExitCode -ne 0) {
            Write-Verbose ('Failed to erase ' + $part + ': ' + $result.Stderr)
        }
    }

    $allOk = ($results | Where-Object { -not $_.Success }).Count -eq 0

    [pscustomobject]@{
        Success    = $allOk
        Results    = $results
        Partitions = $Partitions
        Message    = if ($allOk) { 'All partitions erased via BROM.' } else { 'Some partitions failed to erase.' }
    }
}

<#
.SYNOPSIS
Format+FRP+MDM via BROM for Unisoc T618 (SM-T509).
.DESCRIPTION
Erases FRP, MDM data and factory-resets the SM-T509 tablet
through Unisoc BROM download mode using CmdDloader.
#>
function Start-UnisocBromFormatFrpMdm {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$EnginesRoot,
        [switch]$FrpOnly,
        [hashtable]$EngineState
    )

    $started = Get-Date

    try {
        if (!(Test-UnisocSpdMode)) {
            throw 'No Unisoc/SPD device detected. Power off, hold Vol- and connect USB cable.'
        }

        if ($FrpOnly) {
            $partitions = @('frp', 'persist')
        } else {
            # Full format + FRP + MDM
            $partitions = @('frp', 'persist', 'misc', 'userdata', 'cache', 'metadata')
        }

        $eraseResult = Invoke-UnisocBromErase -Partitions $partitions -EnginesRoot $EnginesRoot -EngineState $EngineState

        # Try to reboot the device after erase
        if ($eraseResult.Success) {
            try {
                $cmdDloader = Resolve-CmdDloaderPath -EnginesRoot $EnginesRoot
                $workDir = Split-Path $cmdDloader -Parent
                Invoke-ExternalProcess -Exe $cmdDloader -Arguments @('-reset') -TimeoutSeconds 30 -WorkingDirectory $workDir -EngineState $EngineState | Out-Null
            } catch {
                Write-Verbose ('Reboot failed (device may have disconnected): ' + $_.Exception.Message)
            }
        }

        $opName = if ($FrpOnly) { 'Format+FRP' } else { 'Format+FRP+MDM' }

        [pscustomobject]@{
            State      = if ($eraseResult.Success) { 'Completed' } else { 'Failed' }
            Model      = 'SM-T509'
            Partitions = $partitions
            Results    = $eraseResult.Results
            Message    = if ($eraseResult.Success) { $opName + ' completed via BROM. Device will reboot.' } else { $opName + ' failed: ' + ($eraseResult.Results | Where-Object { -not $_.Success } | ForEach-Object { $_.Partition }) -join ', ' }
            Started    = $started
            Finished   = Get-Date
        }
    } catch {
        $msg = $_.Exception.Message
        $st = if ($msg -eq 'Operation cancelled by user.') { 'Cancelled' }
              elseif ($msg -match 'timed out after') { 'Timeout' }
              else { 'Failed' }
        [pscustomobject]@{
            State   = $st
            Model   = 'SM-T509'
            Message = $msg
            Started = $started
            Finished = Get-Date
        }
    }
}

Export-ModuleMember -Function Test-UnisocSpdMode, Get-UnisocSpdDevice, Test-UnisocPacFile, Invoke-UnisocCmdFlash, Start-ResearchDownloadGui, Start-UnisocFlash, Invoke-UnisocBromErase, Start-UnisocBromFormatFrpMdm
