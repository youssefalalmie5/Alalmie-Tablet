# Verified engine audit — 2026-11-30

Static inspection only. No executable run, build, deployment or release. This report supersedes earlier unverified extraction claims.

| Archive | Verified EXE size (bytes) | SHA-256 of EXE |
|---|---:|---|
| SK_Tablet_Setup NEW 6.zip | 210144768 | c94fcd4c389d12cd67af63fdbf5748e201626774bb4468496eb1537f92cdd669 |
| Haafedk-Tablet-pass-Haafedk.zip | 16134416 | 227d7343a83a8880e8139887d424daab144bc5bbdbe5ceb7bd686a96d3f1da14 |

Both outer archives were read successfully; the second was authenticated and decrypted with the supplied password. Both payloads have MZ headers. No internal binary has been independently extracted or tested.

| Text marker | SK | Haafedk |
|---|---|---|
| adb.exe | found | found |
| AdbWinApi.dll | found | found |
| AdbWinUsbApi.dll | found | found |
| libusb | found | libusb-1.0.dll found |
| MTP | found | found |
| UsbDk | found | not found |
| libwinpthread-1.dll | not checked | found |

Markers are ASCII/UTF-16LE substring matches, not evidence of standalone files, provenance, behavior or operational compatibility.

## Proposed authorized maintenance mapping (not a transcription of the reference UI)
| Function | Candidate independent engine | Required verification |
|---|---|---|
| Detect tablet / read information | Official Android Platform-Tools (authorized ADB) | Windows device and authorization state |
| Reboot system | Official authorized ADB | compatible device and reconnect test |
| MTP device detection | Windows Portable Devices | compatible driver and connected device |
| USB/COM detection | Windows device APIs | connect/disconnect and driver failure tests |
| Fix Driver | official vendor drivers | signatures, OS compatibility, admin consent |
| Firmware service | manufacturer-supported recovery | exact model, signed matching package, authorized device |
| STOP | application cancellation controller | cancellation only at safe boundaries |

Reference sections: Samsung MTP/ADB, T505, T509, X216, Qualcomm, Fix Driver. Keep each distinct. Exact button labels/order not verified in this audit. Contents of Qualcomm and Fix Driver remain unknown. Do not invent missing buttons or provide protection bypass engines; use authorized official recovery and management methods.

All functions remain unimplemented or untested. No binary engines uploaded. No interface implementation in this commit. Sources for independent components: https://developer.android.com/tools/releases/platform-tools ; https://learn.microsoft.com/en-us/windows/win32/wpd_sdk/windows-portable-devices ; https://libusb.info/ .
