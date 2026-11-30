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

Each section must retain its own distinct command list, order and layout after visual confirmation. Do not invent missing commands. Qualcomm and Fix Driver contents are not available in the supplied screenshots. No UI implementation requested in this commit.

## Components to verify
ADB, AdbWinApi.dll, AdbWinUsbApi.dll, MTP, libusb, UsbDk, libwinpthread-1.dll and chipset-specific components were mentioned in earlier inspection notes; this is not proof of extraction or usability. No binary engines are included in this commit. Use authorized official sources, verify versions, signatures, hashes, dependencies and redistribution conditions. No function is marked working until tested on an authorized compatible tablet. Document unsupported functions and blockers explicitly.

Official starting points: https://developer.android.com/tools/releases/platform-tools ; https://learn.microsoft.com/en-us/windows/win32/wpd_sdk/windows-portable-devices ; https://libusb.info/ ; https://github.com/daynix/UsbDk
