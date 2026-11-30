# Official engine acquisition

No binaries installed, executed, built or published. Download of Google Platform-Tools was attempted from https://dl.google.com/android/repository/platform-tools-latest-windows.zip but failed because the download environment could not resolve dl.google.com. No binary is present in this commit.

| Component | Official source | Status |
|---|---|---|
| ADB, Fastboot and companion DLLs | https://developer.android.com/tools/releases/platform-tools | Download attempted; DNS failure |
| libusb | https://github.com/libusb/libusb/releases | Official release source verified; not downloaded |
| MTP / Windows Portable Devices | https://learn.microsoft.com/en-us/windows/win32/wpd_sdk/wpd-application-programming-interface | Windows API, not a standalone engine package |
| UsbDk | https://github.com/daynix/UsbDk | Candidate upstream; package not downloaded |
| Samsung USB Driver | https://developer.samsung.com/android-usb-driver | Candidate vendor source; package not downloaded |
| libwinpthread | https://packages.msys2.org/ | Candidate package catalog; architecture/version not selected |

Before committing binaries: confirm applicable redistribution terms, version, architecture, SHA-256 and signatures where available. These are connectivity dependencies, not complete model-specific maintenance engines. No device protection bypass tooling included. No build or execution requested.
