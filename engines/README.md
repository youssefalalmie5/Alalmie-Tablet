# Engines folder — current contents

Updated 2026-12-01. Static inspection only: nothing has been installed or executed.

## Connectivity dependencies (committed)

| File | Bytes | SHA-256 | Source | License |
|---|---:|---|---|---|
| platform-tools-latest-windows.zip | 8188601 | `89d108360a…4f09d` | [developer.android.com](https://developer.android.com/tools/releases/platform-tools) | Apache 2.0 |
| Samsung_USB_Driver.part00 + .part01 | 37216544 | `0ecc9e47d…6a20` (joined) | [developer.samsung.com](https://developer.samsung.com/android-usb-driver) | Samsung proprietary |
| UsbDk_1.0.22_x64.msi | 6348800 | `91f6f695e…66a5` | [github.com/daynix/UsbDk](https://github.com/daynix/UsbDk) | Apache 2.0 |
| libusb-1.0.30.7z | 7484182 | `7fb1dfec8…0da0` | [github.com/libusb/libusb](https://github.com/libusb/libusb/releases) | LGPL 2.1 |
| mingw-w64-…libwinpthread-…pkg.tar.zst | 34470 | `c35d6be83…c3ad` | [packages.msys2.org](https://packages.msys2.org/) | MIT/BSD |
| qcom_usb_kernel_drivers_x64.exe | 4310480 | `5e411c005…dda8` | ⚠️ **source not documented** | ⚠️ **unknown** |

## Samsung flashing engine (committed)

| File | Bytes | SHA-256 | Source | License |
|---|---:|---|---|---|
| heimdall-suite-1.4.0-win32.zip | 10013808 | `5a117709470ca5b54b53142fee0b29708ab84174eee226fe90b1184a5787173a` | [glassechidna.com.au/heimdall](https://glassechidna.com.au/heimdall/) via [Bitbucket](https://bitbucket.org/benjamin_dobell/heimdall/downloads/) | MIT |

Contents: `heimdall.exe` (CLI), `heimdall-frontend.exe` (GUI), `libusb-1.0.dll`, Qt4 DLLs, `zadig.exe` (USB driver installer), `README.txt`. Requires [Microsoft Visual C++ 2012 Redistributable](http://www.microsoft.com/en-au/download/details.aspx?id=30679).

## Firmware decompression tools (committed)

| File | Bytes | SHA-256 | Source | License |
|---|---:|---|---|---|
| lz4_win64_v1.10.0.zip | 470693 | `8cb562a53189dfc8a53ec12469b91f1b51a5075036061a86b55738183bf4ab74` | [github.com/lz4/lz4](https://github.com/lz4/lz4/releases/tag/v1.10.0) | BSD 2-Clause |
| 7z2408-extra.7z | 1611651 | `da995d41f5ca3a573b874644237e089a7f063c5dd29c6eff4d0e2ea60ed902a9` | [github.com/ip7z/7zip](https://github.com/ip7z/7zip/releases/tag/24.08) | LGPL 2.1 / BSD 3-Clause |

`lz4.exe` — decompresses Samsung firmware `.lz4` partitions before Heimdall flash.
`7za.exe` — standalone console 7-Zip, extracts `.7z` and `.tar.zst` archives (libusb, libwinpthread).

## Rejoining the Samsung USB driver

```powershell
cmd /c copy /b Samsung_USB_Driver.part00 + Samsung_USB_Driver.part01 SAMSUNG_USB_Driver_v1.9.5.0.exe
# Expected SHA-256: 0ecc9e47d836a7cff7215ec9cdf33dc7f3e416a7d5ededad522b978b2eb84a20
(Get-FileHash .\SAMSUNG_USB_Driver_v1.9.5.0.exe -Algorithm SHA256).Hash
```

## Engines NOT included — user must obtain

| Engine | Purpose | Why not included | Where to get |
|---|---|---|---|
| **Qualcomm firehose loader** (prog_*.mbn) | EDL 9008 flashing for Qualcomm tablets | Device-specific, signed by OEM, proprietary | Firmware package for the specific model |
| **bkerler/edl** or similar EDL tool | Qualcomm EDL protocol handler | Python tool with many dependencies; GPL | [github.com/bkerler/edl](https://github.com/bkerler/edl) |
| **SP Flash Tool** | MediaTek flashing | MediaTek proprietary, cannot redistribute | [spflashtools.com](https://spflashtools.com/) |
| **MTK VCOM driver** | MediaTek preloader USB driver | MediaTek proprietary | Included with SP Flash Tool or vendor site |
| **Unisoc/SPD ResearchDownload** | Spreadtrum/Unisoc flashing | Proprietary | Vendor or service center channels |
| **SPD USB driver** | Spreadtrum preloader USB driver | Proprietary | Vendor or service center channels |

## Still to verify before release

- Authenticode signature of every installer (`Get-TabletInstallerSignature`).
- Redistribution terms of `qcom_usb_kernel_drivers_x64.exe` — origin is not recorded.
- Heimdall 1.4.0 is old (2014); consider building from source or using a newer fork if compatibility issues arise.
- These are connectivity and flashing dependencies. No device protection bypass tooling is included.
