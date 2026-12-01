# Received Windows dependency packages

> **Update 2026-12-01:** the binaries listed here are now committed in `engines/`. See `engines/README.md` for the current inventory and hashes; statements below about downloads failing or no binaries being committed are historical.

Five packages received and statically inspected on 2026-11-30. No execution, installation, build, deployment or release. Binary files are not committed; this is an inventory only.

| Package | Bytes | SHA-256 |
|---|---:|---|
| SAMSUNG_USB_Driver_for_Mobile_Phones_v1.9.5.0.exe | 37216544 | 0ecc9e47d836a7cff7215ec9cdf33dc7f3e416a7d5ededad522b978b2eb84a20 |
| UsbDk_1.0.22_x64.msi | 6348800 | 91f6f695e1e13c656024e6d3b55620bf08d8835ef05ee0496935ba6bb62466a5 |
| libusb-1.0.30.7z | 7484182 | 7fb1dfec805b97983763d7d0ae244320da12add1003d4249c96cc4d586398c79 |
| platform-tools-latest-windows.zip | 8188601 | 89d108360a3bf2924d3bea837239edaccc22fd6ff5befd3787c4348a9fe4f09d |
| mingw-w64-ucrt-x86_64-libwinpthread-14.0.0.r598.ge3d18511f-1-any.pkg.tar.zst | 34470 | c35d6be83d141c8cfbb61f1637dd4b53aac8f5562d766aa26d0741c40bad4e4d |

Platform-Tools internal source.properties confirms revision 37.0.3; ZIP CRC passed and adb.exe, fastboot.exe, AdbWinApi.dll, AdbWinUsbApi.dll and NOTICE.txt are present. Libwinpthread zstd test passed; tar lists ucrt64/bin/libwinpthread-1.dll and COPYING. UsbDk MSI metadata indicates x64 and Red Hat author. Samsung file is a PE32 NSIS installer. LibUSB has valid 7z magic; contents not inspected. Hashes identify received bytes, not verified upstream checksums or signatures. Redistribution terms and compatibility remain unverified. MTP remains a Windows system API. No model-specific engines or protection bypass functions are included. The available upload interface cannot directly transfer these local binary attachments into the repository.