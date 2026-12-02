# Qualcomm EDL 9008 emergency flashing via bkerler/edl
# Supports: SM-T505 (Snapdragon 662), SM-X216 (Snapdragon 695)
# Emergency recovery when device is bricked / won't enter Download Mode.
# Windows PowerShell 5.1 — not tested on real devices yet.

Import-Module (Join-Path $PSScriptRoot '../Connectivity/TabletConnectivity.psm1') -ErrorAction Stop

# ---------------------------------------------------------------- private helpers

function Resolve-EdlToolPath {
    param([Parameter(Mandatory)][string]$EnginesRoot)
    $edlDir = Join-Path $EnginesRoot 'edl'
    $edlPy = Join-Path $edlDir 'edl.py'
    if (!(Test-Path -LiteralPath $edlPy -PathType Leaf)) {
        throw ('edl.py not found. Expected: ' + $edlPy + '. Extract edl-3.52.1.zip to engines\edl\.')
    }
    (Resolve-Path -LiteralPath $edlPy -ErrorAction Stop).Path
}

function Resolve-PythonPath {
    # Try common Python 3 locations on Windows
    foreach ($name in @('python', 'python3', 'py')) {
        $found = Get-Command $name -ErrorAction SilentlyContinue
        if ($found) {
            $ver = & $found.Source --version 2>&1
            if ("$ver" -match 'Python 3\.') { return $found.Source }
        }
    }
    throw 'Python 3.8+ is required for EDL flashing but was not found. Install Python from python.org.'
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

# ---------------------------------------------------------------- EDL detection

<#
.SYNOPSIS
Checks if a Qualcomm device is connected in EDL 9008 mode.
.DESCRIPTION
Looks for USB devices with Qualcomm 9008 VID:PID (05C6:9008).
#>
function Test-QualcommEdlMode {
    [CmdletBinding()]
    param()
    $comPorts = @(Get-TabletCom)
    $edlPorts = @($comPorts | Where-Object {
        $_.Vid -eq '05C6' -and $_.Pid -eq '9008'
    })
    $edlPorts.Count -gt 0
}

<#
.SYNOPSIS
Gets the COM port of a Qualcomm device in EDL 9008 mode.
#>
function Get-QualcommEdlPort {
    [CmdletBinding()]
    param()
    $comPorts = @(Get-TabletCom)
    $edlPorts = @($comPorts | Where-Object {
        $_.Vid -eq '05C6' -and $_.Pid -eq '9008'
    })
    if ($edlPorts.Count -eq 0) {
        throw 'No Qualcomm EDL 9008 device detected. Hold Vol+/Vol- while connecting USB.'
    }
    $edlPorts[0]
}

# ---------------------------------------------------------------- firehose loader

<#
.SYNOPSIS
Finds the firehose programmer (prog_emmc_firehose_*.mbn) for a given model.
.DESCRIPTION
The firehose loader is a signed binary specific to each Qualcomm chipset.
Typically found inside the BL firmware package or supplied separately.
.PARAMETER SearchDir
Directory to search for the firehose programmer file.
.PARAMETER Model
Target model to match the correct programmer.
#>
function Find-QualcommFirehose {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$SearchDir,
        [string]$Model
    )

    if (!(Test-Path -LiteralPath $SearchDir)) {
        throw ('Search directory not found: ' + $SearchDir)
    }

    # Look for prog_emmc_firehose_*.mbn or prog_firehose_*.mbn
    $candidates = @(Get-ChildItem -Path $SearchDir -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^prog_(emmc_)?firehose.*\.mbn$' })

    if ($candidates.Count -eq 0) {
        throw ('No firehose programmer (prog_*firehose*.mbn) found in ' + $SearchDir +
               '. Extract it from the BL firmware package of model ' + $Model + '.')
    }

    # If multiple, prefer the one matching the chipset
    $chipsetMap = @{
        'SM-T505' = 'sm6115'    # Snapdragon 662 / SM6115
        'SM-X216' = 'sm6375'    # Snapdragon 695 / SM6375
    }
    $chipset = $chipsetMap[$Model]
    if ($chipset) {
        $matched = @($candidates | Where-Object { $_.Name -match $chipset })
        if ($matched.Count -gt 0) { return $matched[0].FullName }
    }

    # Fallback: return first found
    Write-Verbose ('Using firehose: ' + $candidates[0].Name)
    $candidates[0].FullName
}

# ---------------------------------------------------------------- EDL flash via bkerler/edl

<#
.SYNOPSIS
Flashes firmware to a Qualcomm device in EDL 9008 mode using bkerler/edl.
.DESCRIPTION
Uses the open-source bkerler/edl Python tool to flash firmware
through Qualcomm Emergency Download mode.
.PARAMETER FirehosePath
Path to the prog_emmc_firehose_*.mbn programmer file.
.PARAMETER XmlPath
Path to the rawprogram XML file describing partitions.
.PARAMETER PatchPath
Path to the patch XML file.
.PARAMETER EnginesRoot
Path to engines folder containing edl tool.
#>
function Invoke-QualcommEdlFlash {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$FirehosePath,
        [Parameter(Mandatory)][string]$FirmwareDir,
        [Parameter(Mandatory)][string]$EnginesRoot,
        [hashtable]$EngineState
    )

    $edlPy = Resolve-EdlToolPath -EnginesRoot $EnginesRoot
    $python = Resolve-PythonPath
    $edlDir = Split-Path $edlPy -Parent

    # Verify firehose exists
    if (!(Test-Path -LiteralPath $FirehosePath -PathType Leaf)) {
        throw ('Firehose programmer not found: ' + $FirehosePath)
    }

    # Verify EDL device connected
    if (!(Test-QualcommEdlMode)) {
        throw 'No Qualcomm EDL 9008 device detected. Connect the tablet in EDL mode.'
    }

    # Find rawprogram and patch XML files in firmware dir
    $rawXml = @(Get-ChildItem -Path $FirmwareDir -Filter 'rawprogram*.xml' -File -ErrorAction SilentlyContinue)
    $patchXml = @(Get-ChildItem -Path $FirmwareDir -Filter 'patch*.xml' -File -ErrorAction SilentlyContinue)

    if ($rawXml.Count -eq 0) {
        throw ('No rawprogram*.xml found in ' + $FirmwareDir + '. This may not be a Qualcomm firmware package.')
    }

    # Build edl command
    # edl.py qdl --loader <firehose> --rawprogram <xml> --patch <xml> --memory emmc
    $edlArgs = @(
        $edlPy,
        'qdl',
        '--loader', $FirehosePath,
        '--memory', 'emmc'
    )
    foreach ($xml in $rawXml) {
        $edlArgs += @('--rawprogram', $xml.FullName)
    }
    foreach ($xml in $patchXml) {
        $edlArgs += @('--patch', $xml.FullName)
    }

    Write-Verbose ('Running EDL flash from: ' + $FirmwareDir)
    $result = Invoke-ExternalProcess -Exe $python -Arguments $edlArgs -TimeoutSeconds 1800 -WorkingDirectory $FirmwareDir -EngineState $EngineState

    [pscustomobject]@{
        Success  = ($result.ExitCode -eq 0)
        ExitCode = $result.ExitCode
        Stdout   = $result.Stdout
        Stderr   = $result.Stderr
    }
}

<#
.SYNOPSIS
Full Qualcomm EDL flash workflow.
.DESCRIPTION
Complete pipeline for emergency flashing:
1. Detect EDL 9008 device
2. Find firehose programmer
3. Flash via bkerler/edl
#>
function Start-QualcommEdlFlash {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$FirmwareDir,
        [Parameter(Mandatory)][string]$EnginesRoot,
        [Parameter(Mandatory)][ValidateSet('SM-T505','SM-X216')][string]$Model,
        [string]$FirehosePath,
        [hashtable]$EngineState
    )

    $started = Get-Date

    try {
        # Step 1: Verify EDL device
        if (!(Test-QualcommEdlMode)) {
            throw 'No Qualcomm EDL 9008 device detected. To enter EDL mode: power off the tablet, hold Vol+ and Vol- together, then connect USB cable.'
        }

        # Step 2: Find firehose programmer
        if (!$FirehosePath -or !(Test-Path -LiteralPath $FirehosePath -PathType Leaf)) {
            Write-Verbose 'Searching for firehose programmer in firmware directory...'
            $FirehosePath = Find-QualcommFirehose -SearchDir $FirmwareDir -Model $Model
        }
        Write-Verbose ('Using firehose: ' + $FirehosePath)

        # Step 3: Flash
        $flashResult = Invoke-QualcommEdlFlash -FirehosePath $FirehosePath -FirmwareDir $FirmwareDir -EnginesRoot $EnginesRoot -EngineState $EngineState

        [pscustomobject]@{
            State    = if ($flashResult.Success) { 'Completed' } else { 'Failed' }
            Model    = $Model
            Firehose = (Split-Path $FirehosePath -Leaf)
            Message  = if ($flashResult.Success) { 'EDL flash completed. Disconnect and power on the device.' } else { 'EDL flash failed. Check logs.' }
            Stdout   = $flashResult.Stdout
            Stderr   = $flashResult.Stderr
            Started  = $started
            Finished = Get-Date
        }
    } catch {
        $msg = $_.Exception.Message
        $st = if ($msg -eq 'Operation cancelled by user.') { 'Cancelled' }
              elseif ($msg -match 'timed out after') { 'Timeout' }
              else { 'Failed' }
        [pscustomobject]@{
            State    = $st
            Model    = $Model
            Message  = $msg
            Started  = $started
            Finished = Get-Date
        }
    }
}

# ---------------------------------------------------------------- EDL partition erase (FRP/MDM)

<#
.SYNOPSIS
Erases specific partitions via EDL 9008 using bkerler/edl tool.
.DESCRIPTION
Uses edl.py to erase partitions in Qualcomm Emergency Download mode.
Supports erasing FRP, persist, misc, userdata for factory reset and FRP removal.
The edl tool's 'e' command erases a named partition from the eMMC/UFS.
.PARAMETER Partitions
Array of partition names to erase (e.g. 'frp', 'persist', 'userdata').
.PARAMETER EnginesRoot
Path to engines folder containing edl tool.
.PARAMETER FirehosePath
Path to the firehose programmer .mbn file. If not provided, searches in EnginesRoot.
.PARAMETER Model
Target model for firehose selection.
#>
function Invoke-QualcommEdlErase {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string[]]$Partitions,
        [Parameter(Mandatory)][string]$EnginesRoot,
        [string]$FirehosePath,
        [string]$Model,
        [hashtable]$EngineState
    )

    $edlPy  = Resolve-EdlToolPath -EnginesRoot $EnginesRoot
    $python = Resolve-PythonPath
    $edlDir = Split-Path $edlPy -Parent

    if (!(Test-QualcommEdlMode)) {
        throw 'No Qualcomm EDL 9008 device detected. Connect the tablet in EDL mode.'
    }

    # Find firehose if not provided
    if (!$FirehosePath -or !(Test-Path -LiteralPath $FirehosePath -PathType Leaf)) {
        $searchDir = Join-Path $EnginesRoot 'edl'
        $FirehosePath = Find-QualcommFirehose -SearchDir $searchDir -Model $Model
    }

    $results = @()
    foreach ($part in $Partitions) {
        Write-Verbose ('Erasing EDL partition: ' + $part)

        # edl.py e <partition> --loader <firehose> --memory emmc
        $eraseArgs = @(
            $edlPy,
            'e', $part,
            '--loader', $FirehosePath,
            '--memory', 'emmc'
        )

        $result = Invoke-ExternalProcess -Exe $python -Arguments $eraseArgs -TimeoutSeconds 120 -WorkingDirectory $edlDir -EngineState $EngineState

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
        Message    = if ($allOk) { 'All partitions erased via EDL.' } else { 'Some partitions failed to erase.' }
    }
}

<#
.SYNOPSIS
Performs Format+FRP+MDM via EDL 9008 for Qualcomm Samsung tablets.
.DESCRIPTION
Erases FRP lock, MDM policy data, and factory-resets a Samsung tablet
via Qualcomm Emergency Download (EDL 9008) mode.
Partitions erased: frp, persist, misc, userdata, cache, metadata.
#>
function Start-QualcommEdlFormatFrpMdm {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$EnginesRoot,
        [Parameter(Mandatory)][ValidateSet('SM-T505','SM-X216')][string]$Model,
        [string]$FirehosePath,
        [hashtable]$EngineState
    )

    $started = Get-Date

    try {
        if (!(Test-QualcommEdlMode)) {
            throw 'No Qualcomm EDL 9008 device detected. Hold Vol+/Vol- and connect USB cable.'
        }

        # FRP + MDM + factory reset partitions
        $partitions = @('frp', 'persist', 'misc', 'userdata', 'cache', 'metadata')

        $eraseResult = Invoke-QualcommEdlErase -Partitions $partitions -EnginesRoot $EnginesRoot -FirehosePath $FirehosePath -Model $Model -EngineState $EngineState

        # Reboot device after erase — edl.py reset command
        if ($eraseResult.Success) {
            $edlPy  = Resolve-EdlToolPath -EnginesRoot $EnginesRoot
            $python = Resolve-PythonPath
            $edlDir = Split-Path $edlPy -Parent
            $rebootArgs = @($edlPy, 'reset', '--memory', 'emmc')
            try {
                Invoke-ExternalProcess -Exe $python -Arguments $rebootArgs -TimeoutSeconds 30 -WorkingDirectory $edlDir -EngineState $EngineState | Out-Null
            } catch {
                Write-Verbose ('Reboot command failed (device may have already disconnected): ' + $_.Exception.Message)
            }
        }

        [pscustomobject]@{
            State      = if ($eraseResult.Success) { 'Completed' } else { 'Failed' }
            Model      = $Model
            Partitions = $partitions
            Results    = $eraseResult.Results
            Message    = if ($eraseResult.Success) { 'Format+FRP+MDM completed via EDL. Device will reboot.' } else { 'Failed: ' + ($eraseResult.Results | Where-Object { -not $_.Success } | ForEach-Object { $_.Partition }) -join ', ' }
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
            Model   = $Model
            Message = $msg
            Started = $started
            Finished = Get-Date
        }
    }
}

Export-ModuleMember -Function Test-QualcommEdlMode, Get-QualcommEdlPort, Find-QualcommFirehose, Invoke-QualcommEdlFlash, Start-QualcommEdlFlash, Invoke-QualcommEdlErase, Start-QualcommEdlFormatFrpMdm
