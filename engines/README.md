# Engines folder — current contents

Updated 2026-12-01. The binaries below are now committed in this folder (earlier text said none were present). Static inspection only: nothing has been installed or executed.

| File | Bytes | SHA-256 | Notes |
|---|---:|---|---|
| platform-tools-latest-windows.zip | 8188601 | 89d108360a3bf2924d3bea837239edaccc22fd6ff5befd3787c4348a9fe4f09d | Google Platform-Tools 37.0.3: adb.exe, fastboot.exe, AdbWinApi.dll, AdbWinUsbApi.dll |
| Samsung_USB_Driver.part00 + .part01 | 20971520 + 16245024 | see below | Split copy of SAMSUNG_USB_Driver_for_Mobile_Phones_v1.9.5.0.exe (NSIS installer) |
| UsbDk_1.0.22_x64.msi | 6348800 | 91f6f695e1e13c656024e6d3b55620bf08d8835ef05ee0496935ba6bb62466a5 | Red Hat UsbDk runtime, x64 |
| libusb-1.0.30.7z | 7484182 | 7fb1dfec805b97983763d7d0ae244320da12add1003d4249c96cc4d586398c79 | libusb Windows binaries |
| mingw-w64-ucrt-x86_64-libwinpthread-…-any.pkg.tar.zst | 34470 | c35d6be83d141c8cfbb61f1637dd4b53aac8f5562d766aa26d0741c40bad4e4d | libwinpthread-1.dll (MSYS2 UCRT64) |
| qcom_usb_kernel_drivers_x64.exe | 4310480 | 5e411c00535513b193ce8eb98be768bb1732a10911657b8bd12b73af8af5dda8 | .NET installer; **source and license not documented yet** |

## Rejoining the Samsung driver

The two parts rejoin byte-for-byte to the original installer
(SHA-256 `0ecc9e47d836a7cff7215ec9cdf33dc7f3e416a7d5ededad522b978b2eb84a20`, 37216544 bytes, verified 2026-12-01).

```powershell
cmd /c copy /b Samsung_USB_Driver.part00 + Samsung_USB_Driver.part01 SAMSUNG_USB_Driver_v1.9.5.0.exe
(Get-FileHash .\SAMSUNG_USB_Driver_v1.9.5.0.exe -Algorithm SHA256).Hash
```

## Still to verify before release

- Authenticode signature of every installer (`Get-TabletInstallerSignature`).
- Redistribution terms of each package, especially the Qualcomm driver, whose origin is not recorded.
- These are connectivity dependencies only, not model-specific service engines. No device protection bypass tooling is included.
