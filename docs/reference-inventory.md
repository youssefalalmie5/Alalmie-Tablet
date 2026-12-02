# Alalmie Tablet — reference inventory

Storage and documentation only. No execution, build, release or deployment. No changes to Alalmie Tool Pro.

## Verified outer archive inventory
- `SK_Tablet_Setup NEW 6.zip`: `SK_Tablet_Setup.exe`, 210144768 bytes, ZIP Deflate.
- `Haafedk-Tablet-pass-Haafedk.zip`: `Haafedk-Tablet-pass-Haafedk.exe`, 16134416 bytes, encrypted ZIP method 99 (AES marker). No executable was run. The internal engines are not verified as separate files by this inventory.

## Reference UI scope (from supplied screenshots and prior discussion)
- Samsung MTP / ADB
- T505
- T509
- X216
- Qualcomm
- Fix Driver

Each section must retain its own distinct command list, order and layout after visual confirmation. Do not invent missing commands. Qualcomm and Fix Driver contents are not available in the supplied screenshots.

## Implementation status (updated 2026-12-02)

All buttons across all pages are now connected to real engine calls. No fake/hardcoded success messages remain.

### New flash module functions
| Module | Function | Purpose |
|---|---|---|
| SamsungFlash | `Invoke-SamsungHeimdallErase` | Erase partitions via Heimdall zero-fill flash |
| SamsungFlash | `Start-SamsungFormatFromDownload` | Factory reset (userdata/cache) via Download Mode |
| QualcommFlash | `Invoke-QualcommEdlErase` | Erase partitions via edl.py |
| QualcommFlash | `Start-QualcommEdlFormatFrpMdm` | Erase FRP+MDM+factory reset via EDL |
| UnisocFlash | `Invoke-UnisocBromErase` | Erase partitions via CmdDloader |
| UnisocFlash | `Start-UnisocBromFormatFrpMdm` | Erase FRP+MDM via BROM (supports -FrpOnly) |

### GUI safety features
- **Model validation** (`Confirm-ModelMatch`): ADB check before dangerous ops
- **Concurrent operation guard** (`Invoke-BackgroundOperation`): prevents parallel ops
- **UI event pumping** (`Update-UIEvents`): prevents WPF freeze during long ops
- **Cancel checking** (`Assert-NotCancelled`): checks between steps, kills processes
- **STOP button**: kills running process via shared `$script:engineState` hashtable, sets CANCELLING state, waits for catch+finally cleanup
- **Operation state distinction** (`Set-Completed`): Completed / Failed / Cancelled / Timeout — each with distinct color and label
- **Shared hashtable** (`$script:engineState`): solves `$script:` scope isolation between GUI (.ps1) and flash modules (.psm1)
- **Async output reading** (`ReadToEndAsync`): prevents deadlock on large stdout/stderr

### Test suite (added 2026-12-02)
`tests/Test-EngineOperations.ps1` — 18 test cases using `tests/mock_process.py`:
- Process success, failure, crash (exit 0/1/99)
- Timeout detection and kill
- Cancel via EngineState.CancelRequested
- Large stdout/stderr (2 MB each) without deadlock
- Process tracking (RunningProcess set/cleared)
- Backward compatibility (no EngineState)
- Resource cleanup after failure, timeout, cancel
- Sequential operations after each state transition
- State message distinction (Cancelled vs Timeout vs Failed)
- Concurrent operation guard logic

Requires: Windows PowerShell 5.1 + Python 3.

### Status: all operations need testing on real devices
No function is marked "100% working" — all need verification on target hardware (SM-T505, SM-T509, SM-X216) per CLAUDE.md rule 4.

## Components to verify
ADB, AdbWinApi.dll, AdbWinUsbApi.dll, MTP, libusb, UsbDk, libwinpthread-1.dll and chipset-specific components were mentioned in earlier inspection notes; this is not proof of extraction or usability. No binary engines are included in this commit. Use authorized official sources, verify versions, signatures, hashes, dependencies and redistribution conditions. No function is marked working until tested on an authorized compatible tablet. Document unsupported functions and blockers explicitly.

Official starting points: https://developer.android.com/tools/releases/platform-tools ; https://learn.microsoft.com/en-us/windows/win32/wpd_sdk/windows-portable-devices ; https://libusb.info/ ; https://github.com/daynix/UsbDk
