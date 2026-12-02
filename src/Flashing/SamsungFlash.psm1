# Samsung Download Mode flashing via Heimdall
# Supports: SM-T505 (Snapdragon 662), SM-X216 (Snapdragon 695)
# Firmware format: Samsung tar.md5 (BL, AP, CP, CSC/HOME_CSC)
# Windows PowerShell 5.1 — not tested on real devices yet.

Import-Module (Join-Path $PSScriptRoot '../Connectivity/TabletConnectivity.psm1') -ErrorAction Stop

# ---------------------------------------------------------------- private helpers

function Resolve-HeimdallPath {
    param([Parameter(Mandatory)][string]$EnginesRoot)
    $exe = Join-Path $EnginesRoot 'heimdall\heimdall.exe'
    if (!(Test-Path -LiteralPath $exe -PathType Leaf)) {
        throw ('Heimdall not found. Expected: ' + $exe + '. Extract heimdall-suite-1.4.0-win32.zip to engines\heimdall\.')
    }
    (Resolve-Path -LiteralPath $exe -ErrorAction Stop).Path
}

function Resolve-Lz4Path {
    param([Parameter(Mandatory)][string]$EnginesRoot)
    $exe = Join-Path $EnginesRoot 'lz4\lz4.exe'
    if (!(Test-Path -LiteralPath $exe -PathType Leaf)) {
        throw ('lz4.exe not found. Expected: ' + $exe + '. Extract lz4_win64_v1.10.0.zip to engines\lz4\.')
    }
    (Resolve-Path -LiteralPath $exe -ErrorAction Stop).Path
}

function Invoke-ExternalTool {
    param(
        [Parameter(Mandatory)][string]$Exe,
        [Parameter(Mandatory)][string[]]$Arguments,
        [int]$TimeoutSeconds = 600,
        [hashtable]$EngineState
    )
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = ($Arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true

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
    [pscustomobject]@{
        ExitCode = $proc.ExitCode
        Stdout   = $stdout
        Stderr   = $stderr
    }
}

# ---------------------------------------------------------------- firmware extraction

<#
.SYNOPSIS
Extracts a Samsung firmware .tar.md5 file and decompresses .lz4 partitions.
.DESCRIPTION
Samsung firmware comes as tar.md5 archives (BL, AP, CP, CSC).
Inside are partition images, often compressed with lz4.
This function extracts all, decompresses .lz4 files, and returns
the list of partition image files ready for Heimdall.
#>
function Expand-SamsungFirmware {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$FirmwarePath,
        [Parameter(Mandatory)][string]$OutputDir,
        [Parameter(Mandatory)][string]$EnginesRoot,
        [hashtable]$EngineState
    )

    if (!(Test-Path -LiteralPath $FirmwarePath -PathType Leaf)) {
        throw ('Firmware file not found: ' + $FirmwarePath)
    }
    if (!(Test-Path -LiteralPath $OutputDir)) {
        New-Item -Path $OutputDir -ItemType Directory -Force | Out-Null
    }

    $lz4 = Resolve-Lz4Path -EnginesRoot $EnginesRoot

    # tar.md5 is a standard tar with an MD5 checksum appended.
    # Use 7za.exe (from engines) or system tar to extract.
    $sevenZa = Join-Path $EnginesRoot '7za\7za.exe'
    if (!(Test-Path -LiteralPath $sevenZa -PathType Leaf)) {
        throw ('7za.exe not found. Expected: ' + $sevenZa + '. Extract 7z2408-extra.7z to engines\7za\.')
    }

    Write-Verbose ('Extracting: ' + $FirmwarePath)
    $result = Invoke-ExternalTool -Exe $sevenZa -Arguments @('x', '-y', "-o$OutputDir", $FirmwarePath) -EngineState $EngineState
    if ($result.ExitCode -ne 0) {
        throw ('Extraction failed (exit ' + $result.ExitCode + '): ' + $result.Stderr)
    }

    # Some AP files contain nested tar archives
    $innerTars = @(Get-ChildItem -Path $OutputDir -Filter '*.tar' -File -ErrorAction SilentlyContinue)
    foreach ($innerTar in $innerTars) {
        Write-Verbose ('Extracting inner tar: ' + $innerTar.Name)
        $innerResult = Invoke-ExternalTool -Exe $sevenZa -Arguments @('x', '-y', "-o$OutputDir", $innerTar.FullName) -EngineState $EngineState
        if ($innerResult.ExitCode -eq 0) {
            Remove-Item -LiteralPath $innerTar.FullName -Force -ErrorAction SilentlyContinue
        }
    }

    # Decompress .lz4 files
    $lz4Files = @(Get-ChildItem -Path $OutputDir -Filter '*.lz4' -File -ErrorAction SilentlyContinue)
    foreach ($lz4File in $lz4Files) {
        Write-Verbose ('Decompressing: ' + $lz4File.Name)
        $decompressed = Join-Path $OutputDir ($lz4File.BaseName)
        $decResult = Invoke-ExternalTool -Exe $lz4 -Arguments @('-d', '-f', $lz4File.FullName, $decompressed) -EngineState $EngineState
        if ($decResult.ExitCode -ne 0) {
            throw ('LZ4 decompression failed for ' + $lz4File.Name + ': ' + $decResult.Stderr)
        }
        Remove-Item -LiteralPath $lz4File.FullName -Force -ErrorAction SilentlyContinue
    }

    # Return list of extracted partition images
    $images = @(Get-ChildItem -Path $OutputDir -File -ErrorAction Stop |
        Where-Object { $_.Extension -in @('.img', '.bin', '.pit') -or $_.Name -match '\.(img|bin|pit)$' })

    if ($images.Count -eq 0) {
        throw 'No partition images found after extraction. Check the firmware file.'
    }

    Write-Verbose ($images.Count.ToString() + ' partition images ready.')
    $images
}

# ---------------------------------------------------------------- partition mapping

<#
.SYNOPSIS
Maps Samsung firmware partition filenames to Heimdall partition names.
.DESCRIPTION
Samsung firmware uses naming like boot.img.lz4, system.img.lz4, etc.
Heimdall needs the PIT partition name. This maps common ones.
#>
function Get-SamsungPartitionMap {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Model
    )

    # Common Samsung partition names (Heimdall PIT names)
    $commonMap = @{
        'boot.img'           = 'BOOT'
        'recovery.img'       = 'RECOVERY'
        'system.img'         = 'SYSTEM'
        'vendor.img'         = 'VENDOR'
        'userdata.img'       = 'USERDATA'
        'cache.img'          = 'CACHE'
        'dtbo.img'           = 'DTBO'
        'vbmeta.img'         = 'VBMETA'
        'super.img'          = 'SUPER'
        'param.bin'          = 'PARAM'
        'cm.bin'             = 'CM'
        'sboot.bin'          = 'BOOTLOADER'
        'up_param.bin'       = 'UP_PARAM'
        'modem.bin'          = 'MODEM'
        'modem_debug.bin'    = 'MODEM'
    }

    # Model-specific adjustments
    switch -Wildcard ($Model) {
        'SM-T505*' {
            # Snapdragon 662 — A/B partition scheme
            $commonMap['vbmeta_system.img'] = 'VBMETA_SYSTEM'
            $commonMap['vbmeta_vendor.img'] = 'VBMETA_VENDOR'
            $commonMap['product.img']       = 'PRODUCT'
            $commonMap['odm.img']           = 'ODM'
        }
        'SM-X216*' {
            # Snapdragon 695 — newer partition layout
            $commonMap['vbmeta_system.img'] = 'VBMETA_SYSTEM'
            $commonMap['vbmeta_vendor.img'] = 'VBMETA_VENDOR'
            $commonMap['vendor_boot.img']   = 'VENDOR_BOOT'
            $commonMap['init_boot.img']     = 'INIT_BOOT'
            $commonMap['product.img']       = 'PRODUCT'
            $commonMap['odm.img']           = 'ODM'
        }
    }
    $commonMap
}

# ---------------------------------------------------------------- Heimdall flash

<#
.SYNOPSIS
Detects Samsung device in Download Mode via Heimdall.
.OUTPUTS
Boolean — $true if device detected, $false otherwise.
#>
function Test-SamsungDownloadMode {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$EnginesRoot,
        [hashtable]$EngineState
    )
    $heimdall = Resolve-HeimdallPath -EnginesRoot $EnginesRoot
    $result = Invoke-ExternalTool -Exe $heimdall -Arguments @('detect') -TimeoutSeconds 15 -EngineState $EngineState
    $result.ExitCode -eq 0
}

<#
.SYNOPSIS
Reads the PIT (Partition Information Table) from a Samsung device in Download Mode.
#>
function Get-SamsungPit {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$EnginesRoot,
        [Parameter(Mandatory)][string]$OutputPath,
        [hashtable]$EngineState
    )
    $heimdall = Resolve-HeimdallPath -EnginesRoot $EnginesRoot
    $result = Invoke-ExternalTool -Exe $heimdall -Arguments @('download-pit', '--output', $OutputPath) -TimeoutSeconds 30 -EngineState $EngineState
    if ($result.ExitCode -ne 0) {
        throw ('PIT download failed: ' + $result.Stderr)
    }
    $OutputPath
}

<#
.SYNOPSIS
Prints PIT partition list from a PIT file.
#>
function Show-SamsungPit {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$EnginesRoot,
        [Parameter(Mandatory)][string]$PitPath,
        [hashtable]$EngineState
    )
    $heimdall = Resolve-HeimdallPath -EnginesRoot $EnginesRoot
    $result = Invoke-ExternalTool -Exe $heimdall -Arguments @('print-pit', '--file', $PitPath) -TimeoutSeconds 15 -EngineState $EngineState
    if ($result.ExitCode -ne 0) {
        throw ('PIT print failed: ' + $result.Stderr)
    }
    $result.Stdout
}

<#
.SYNOPSIS
Flashes Samsung firmware via Heimdall (Download Mode).
.DESCRIPTION
Takes a directory of extracted firmware images and flashes each partition
to the connected Samsung device in Download Mode.
.PARAMETER FirmwareDir
Directory containing extracted firmware partition images.
.PARAMETER EnginesRoot
Path to the engines folder.
.PARAMETER Model
Target model (SM-T505, SM-X216) for partition mapping.
.PARAMETER NoReboot
If set, device stays in Download Mode after flash (for multi-step flash).
.PARAMETER PartitionFilter
Optional list of specific partitions to flash (e.g. 'BOOT','SYSTEM').
If empty, all recognized partitions are flashed.
#>
function Invoke-SamsungHeimdallFlash {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$FirmwareDir,
        [Parameter(Mandatory)][string]$EnginesRoot,
        [Parameter(Mandatory)][string]$Model,
        [switch]$NoReboot,
        [string[]]$PartitionFilter,
        [hashtable]$EngineState
    )

    $heimdall = Resolve-HeimdallPath -EnginesRoot $EnginesRoot

    # Verify device is in Download Mode
    if (!(Test-SamsungDownloadMode -EnginesRoot $EnginesRoot -EngineState $EngineState)) {
        throw 'No Samsung device detected in Download Mode. Connect the tablet and enter Download Mode first.'
    }

    # Get partition map for model
    $partMap = Get-SamsungPartitionMap -Model $Model

    # Find firmware files and build flash arguments
    $flashArgs = @('flash')
    $matchCount = 0

    $files = @(Get-ChildItem -Path $FirmwareDir -File -ErrorAction Stop)
    foreach ($file in $files) {
        $partName = $partMap[$file.Name]
        if (!$partName) { continue }
        if ($PartitionFilter -and $PartitionFilter.Count -gt 0 -and $partName -notin $PartitionFilter) { continue }

        $flashArgs += @('--' + $partName, $file.FullName)
        $matchCount++
        Write-Verbose ('Queued: ' + $file.Name + ' -> ' + $partName)
    }

    if ($matchCount -eq 0) {
        throw ('No recognized partition files found in ' + $FirmwareDir + ' for model ' + $Model + '.')
    }

    if (!$NoReboot) { $flashArgs += '--no-reboot' }  # Heimdall reboots by default; --no-reboot to prevent

    Write-Verbose ('Flashing ' + $matchCount + ' partitions via Heimdall...')
    $result = Invoke-ExternalTool -Exe $heimdall -Arguments $flashArgs -TimeoutSeconds 1800 -EngineState $EngineState

    [pscustomobject]@{
        Success        = ($result.ExitCode -eq 0)
        ExitCode       = $result.ExitCode
        PartitionCount = $matchCount
        Model          = $Model
        Stdout         = $result.Stdout
        Stderr         = $result.Stderr
    }
}

<#
.SYNOPSIS
Full Samsung flash workflow: extract firmware then flash via Heimdall.
.DESCRIPTION
Complete pipeline:
1. Extract tar.md5 firmware files (BL, AP, CP, CSC)
2. Decompress lz4 partitions
3. Flash all partitions via Heimdall
#>
function Start-SamsungFlash {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string[]]$FirmwareFiles,
        [Parameter(Mandatory)][string]$EnginesRoot,
        [Parameter(Mandatory)][ValidateSet('SM-T505','SM-X216')][string]$Model,
        [string]$WorkDir,
        [switch]$NoReboot,
        [string[]]$PartitionFilter,
        [hashtable]$EngineState
    )

    $started = Get-Date

    if (!$WorkDir) { $WorkDir = Join-Path $env:TEMP ('SamsungFlash_' + (Get-Date -Format 'yyyyMMdd_HHmmss')) }
    if (!(Test-Path -LiteralPath $WorkDir)) {
        New-Item -Path $WorkDir -ItemType Directory -Force | Out-Null
    }

    try {
        # Step 1: Extract all firmware archives
        $allImages = @()
        foreach ($fw in $FirmwareFiles) {
            if (!(Test-Path -LiteralPath $fw -PathType Leaf)) {
                throw ('Firmware file not found: ' + $fw)
            }
            Write-Verbose ('Extracting: ' + (Split-Path $fw -Leaf))
            $images = @(Expand-SamsungFirmware -FirmwarePath $fw -OutputDir $WorkDir -EnginesRoot $EnginesRoot -EngineState $EngineState)
            $allImages += $images
        }

        Write-Verbose ('Total images extracted: ' + $allImages.Count)

        # Step 2: Flash via Heimdall
        $flashResult = Invoke-SamsungHeimdallFlash -FirmwareDir $WorkDir -EnginesRoot $EnginesRoot -Model $Model -NoReboot:$NoReboot -PartitionFilter $PartitionFilter -EngineState $EngineState

        [pscustomobject]@{
            State          = if ($flashResult.Success) { 'Completed' } else { 'Failed' }
            Model          = $Model
            PartitionCount = $flashResult.PartitionCount
            WorkDir        = $WorkDir
            ExitCode       = $flashResult.ExitCode
            Message        = if ($flashResult.Success) { 'Flash completed. Device will reboot.' } else { 'Flash failed. Check logs.' }
            Stdout         = $flashResult.Stdout
            Stderr         = $flashResult.Stderr
            Started        = $started
            Finished       = Get-Date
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
            WorkDir  = $WorkDir
            Started  = $started
            Finished = Get-Date
        }
    }
}

# ---------------------------------------------------------------- partition erase (format)

<#
.SYNOPSIS
Erases one or more partitions on a Samsung device in Download Mode via Heimdall.
.DESCRIPTION
Uses 'heimdall flash --<PARTITION> <empty_file>' to erase partitions.
Heimdall does not have a native erase command, so we flash a minimal
(512-byte zero-filled) image to each target partition.
This is the standard method used by Samsung service tools.
.PARAMETER Partitions
Array of partition names to erase (e.g. 'USERDATA', 'CACHE', 'FRP').
.PARAMETER EnginesRoot
Path to engines folder containing Heimdall.
.PARAMETER NoReboot
If set, device stays in Download Mode after erase.
#>
function Invoke-SamsungHeimdallErase {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string[]]$Partitions,
        [Parameter(Mandatory)][string]$EnginesRoot,
        [switch]$NoReboot,
        [hashtable]$EngineState
    )

    $heimdall = Resolve-HeimdallPath -EnginesRoot $EnginesRoot

    # Verify device is in Download Mode
    if (!(Test-SamsungDownloadMode -EnginesRoot $EnginesRoot -EngineState $EngineState)) {
        throw 'No Samsung device detected in Download Mode. Enter Download Mode first.'
    }

    # Create a minimal zero-filled file (512 bytes) to flash as "erase"
    $tempDir = Join-Path $env:TEMP ('HeimdallErase_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
    New-Item -Path $tempDir -ItemType Directory -Force | Out-Null

    $results = @()
    try {
        foreach ($part in $Partitions) {
            $emptyFile = Join-Path $tempDir ($part.ToLower() + '_empty.img')
            # Create a zero-filled file — Heimdall needs a file to flash
            $bytes = New-Object byte[] 512
            [System.IO.File]::WriteAllBytes($emptyFile, $bytes)

            Write-Verbose ('Erasing partition: ' + $part)

            $eraseArgs = @('flash', ('--' + $part), $emptyFile, '--no-reboot')
            $result = Invoke-ExternalTool -Exe $heimdall -Arguments $eraseArgs -TimeoutSeconds 120 -EngineState $EngineState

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

        # Reboot device if requested
        if (!$NoReboot) {
            Write-Verbose 'Rebooting device after erase...'
            $rebootResult = Invoke-ExternalTool -Exe $heimdall -Arguments @('close-pc-screen') -TimeoutSeconds 30 -EngineState $EngineState
            # close-pc-screen triggers reboot on Samsung devices
        }

        $allOk = ($results | Where-Object { -not $_.Success }).Count -eq 0

        [pscustomobject]@{
            Success    = $allOk
            Results    = $results
            Partitions = $Partitions
            Message    = if ($allOk) { 'All partitions erased successfully.' } else { 'Some partitions failed to erase.' }
        }
    } finally {
        # Cleanup temp files
        Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

<#
.SYNOPSIS
Erases userdata and cache partitions from a Samsung device in Download Mode.
.DESCRIPTION
Factory-resets a Samsung tablet by erasing USERDATA and CACHE partitions
through Heimdall while in Download Mode. This is the "Format From Download" operation.
#>
function Start-SamsungFormatFromDownload {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$EnginesRoot,
        [Parameter(Mandatory)][ValidateSet('SM-T505','SM-X216')][string]$Model,
        [switch]$NoReboot,
        [hashtable]$EngineState
    )

    $started = Get-Date

    try {
        if (!(Test-SamsungDownloadMode -EnginesRoot $EnginesRoot -EngineState $EngineState)) {
            throw 'No Samsung device in Download Mode. Enter Download Mode first.'
        }

        $partitions = @('USERDATA', 'CACHE')
        # SM-X216 uses super partition — CACHE may not exist separately
        if ($Model -eq 'SM-X216') {
            $partitions = @('USERDATA')
        }

        $eraseResult = Invoke-SamsungHeimdallErase -Partitions $partitions -EnginesRoot $EnginesRoot -NoReboot:$NoReboot -EngineState $EngineState

        [pscustomobject]@{
            State      = if ($eraseResult.Success) { 'Completed' } else { 'Failed' }
            Model      = $Model
            Partitions = $partitions
            Results    = $eraseResult.Results
            Message    = if ($eraseResult.Success) { 'Format completed. Device will reboot.' } else { 'Format failed: ' + ($eraseResult.Results | Where-Object { -not $_.Success } | ForEach-Object { $_.Partition }) -join ', ' }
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

Export-ModuleMember -Function Expand-SamsungFirmware, Get-SamsungPartitionMap, Test-SamsungDownloadMode, Get-SamsungPit, Show-SamsungPit, Invoke-SamsungHeimdallFlash, Start-SamsungFlash, Invoke-SamsungHeimdallErase, Start-SamsungFormatFromDownload
