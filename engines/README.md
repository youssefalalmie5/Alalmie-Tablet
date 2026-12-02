# Engines folder — current contents

Updated 2026-12-02. Static inspection only: nothing has been installed or executed.

## 1. Connectivity dependencies

| File | Bytes | SHA-256 | Source | License |
|---|---:|---|---|---|
| platform-tools-latest-windows.zip | 8188601 | `89d108360a3bf2924d3bea837239edaccc22fd6ff5befd3787c4348a9fe4f09d` | [developer.android.com](https://developer.android.com/tools/releases/platform-tools) | Apache 2.0 |
| Samsung_USB_Driver.part00 + .part01 | 37216544 | `0ecc9e47d836a7cff7215ec9cdf33dc7f3e416a7d5ededad522b978b2eb84a20` (joined) | [developer.samsung.com](https://developer.samsung.com/android-usb-driver) | Samsung proprietary |
| UsbDk_1.0.22_x64.msi | 6348800 | `91f6f695e1e13c656024e6d3b55620bf08d8835ef05ee0496935ba6bb62466a5` | [github.com/daynix/UsbDk](https://github.com/daynix/UsbDk) | Apache 2.0 |
| libusb-1.0.30.7z | 7484182 | `7fb1dfec805b97983763d7d0ae244320da12add1003d4249c96cc4d586398c79` | [github.com/libusb/libusb](https://github.com/libusb/libusb/releases) | LGPL 2.1 |
| mingw-w64-…libwinpthread-…pkg.tar.zst | 34470 | `c35d6be83d141c8cfbb61f1637dd4b53aac8f5562d766aa26d0741c40bad4e4d` | [packages.msys2.org](https://packages.msys2.org/) | MIT/BSD |
| qcom_usb_kernel_drivers_x64.exe | 4310480 | `5e411c00535513b193ce8eb98be768bb1732a10911657b8bd12b73af8af5dda8` | ⚠️ **source not documented** | ⚠️ **unknown** |
| MediaTek_USB_VCOM_drivers.rar | 6433426 | `36a4b0da19e8bc1042d9c7bbf2df5ebdf10c2803ce6fa20916664c87b69f0324` | public.boxcloud.com | MediaTek proprietary |
| SPD_Driver_R4.24.2705.zip | 8929184 | `68395b1dd1e96c8458606a29e222ad4905e3ad22d1085ab6be42f867fba5db7c` | spreadtrumdriver.com | Spreadtrum/Unisoc proprietary |

## 2. Samsung flashing engine

| File | Bytes | SHA-256 | Source | License |
|---|---:|---|---|---|
| heimdall-suite-1.4.0-win32.zip | 10013808 | `5a117709470ca5b54b53142fee0b29708ab84174eee226fe90b1184a5787173a` | [glassechidna.com.au/heimdall](https://glassechidna.com.au/heimdall/) via [Bitbucket](https://bitbucket.org/benjamin_dobell/heimdall/downloads/) | MIT |

Contents: `heimdall.exe` (CLI), `heimdall-frontend.exe` (GUI), `libusb-1.0.dll`, Qt4 DLLs, `zadig.exe` (USB driver installer), `README.txt`. Requires [Microsoft Visual C++ 2012 Redistributable](http://www.microsoft.com/en-au/download/details.aspx?id=30679).

**Erase capability (added 2026-12-02):** Heimdall has no native erase command. The tool erases partitions by flashing minimal 512-byte zero-filled temp files via `heimdall flash --<partition> <zero-file> --no-reboot`. Used for Format From Download (userdata/cache wipe) on T505 and X216.

## 3. Qualcomm flashing engines

| File | Bytes | SHA-256 | Source | License |
|---|---:|---|---|---|
| QPST_Tool_2.7.496.rar | 55073735 | `ec50aa018d31b62e5d52b330fbd3bd610eb6e72ba53d032081bb96b61a954ca3` | ava3.androidfilehost.com | Qualcomm proprietary |
| edl-3.52.1.zip | 7772831 | `d43ef18fefdc8aa0dffdacb3fb0c6bdde7f3d75a3a8c372ee9d0086774a041e8` | [github.com/bkerler/edl](https://github.com/bkerler/edl) | GPLv3 |

**QPST** (Qualcomm Product Support Tools) includes QFIL for EDL 9008 flashing. Requires a device-specific firehose programmer (`prog_emmc_firehose_*.mbn`) from the firmware package of the target model.

**edl** (bkerler) is an open-source Python-based EDL client. Contains 75 files including Qualcomm 9008 USB drivers for Windows (`Drivers/Windows/`). Requires Python 3.8+ and dependencies listed in its `requirements.txt`.

**Erase capability (added 2026-12-02):** `edl.py e <partition> --loader <firehose> --memory emmc` erases individual partitions. Used for Format+FRP+MDM EDL (erases frp, persist, misc, userdata, cache, metadata) on T505 and X216. After erase, `edl.py reset` reboots the device.

## 4. Unisoc/SPD flashing engine

| File | Bytes | SHA-256 | Source | License |
|---|---:|---|---|---|
| SPDResearchToolR24.0.0003.7z | 2893498 | `368b58e8f9a0f0b890d01d8045b68e066d13d4abc02f66d33bf861015ab9442a` | Spreadtrum/Unisoc official | Unisoc proprietary |

SPD Research Tool R24.0.0003 (ResearchDownload). Contains `ResearchDownload.exe` (GUI), `CmdDloader.exe` (CLI), and supporting DLLs. Used for flashing Unisoc/Spreadtrum chipset devices (e.g. SM-T509 with Unisoc T618). Requires SPD USB drivers (included separately above).

**Erase capability (added 2026-12-02):** `CmdDloader.exe -erase <partition>` erases individual partitions. Used for Format+FRP+MDM BROM (erases frp, persist, misc, userdata, cache, metadata) and Format+FRP Only (erases frp, persist) on T509. After erase, `-reset` reboots the device.

## 5. MediaTek flashing engine

| File | Bytes | SHA-256 | Source | License |
|---|---:|---|---|---|
| SP_Flash_Tool_V6.2404_Win.zip | 12531585 | `706e390479b7ea12b8a289a11e4bba599b8067016cbe0144658d493cdab724f2` | cdn.spflashtools.com | MediaTek proprietary |

SP Flash Tool V6.2404 for Windows. Contains `flash_tool.exe`, Qt5 DLLs, and supporting libraries (24 files total). Requires MediaTek USB VCOM drivers (included separately above).

## 6. Firmware decompression tools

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

## Engine NOT included — model-specific

| Engine | Purpose | Where to get |
|---|---|---|
| **Qualcomm firehose loader** (prog_*.mbn) | EDL 9008 flashing for Qualcomm tablets | Firmware package for the specific model |

The firehose loader is a digitally-signed binary specific to each Qualcomm chipset. It cannot be bundled as a generic engine — the user must provide the correct one for their tablet model.

## Still to verify before release

- Authenticode signature of every installer (`Get-TabletInstallerSignature`).
- Redistribution terms of `qcom_usb_kernel_drivers_x64.exe` — origin is not recorded.
- Redistribution terms of QPST, SP Flash Tool, MediaTek VCOM drivers, and SPD drivers — all proprietary.
- Heimdall 1.4.0 is old (2014); consider building from source or using a newer fork if compatibility issues arise.
- edl-3.52.1 requires Python runtime; consider bundling with PyInstaller for end users.
- These are connectivity and flashing dependencies. No device protection bypass tooling is included.
