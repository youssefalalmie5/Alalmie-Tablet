# Official downloads — Windows

> **Update 2026-12-01:** the binaries listed here are now committed in `engines/`. See `engines/README.md` for the current inventory and hashes; statements below about downloads failing or no binaries being committed are historical.

Verified upstream pages, 2026-11-30. No binaries committed, no execution or build.

| Dependency | Official download/source | Status |
|---|---|---|
| ADB, Fastboot, companion DLLs | https://developer.android.com/tools/releases/platform-tools | Direct download https://dl.google.com/android/repository/platform-tools-latest-windows.zip attempted; DNS resolution failed |
| Platform-Tools alternative | Android Studio SDK Manager, documented on the same official page | Not downloaded |
| libusb | https://github.com/libusb/libusb/releases | Windows archive v1.0.30 download attempted; DNS resolution of github.com failed |
| UsbDk | https://github.com/daynix/UsbDk/releases | Official release page verified; package not downloaded |
| Samsung USB driver | https://developer.samsung.com/android-usb-driver | Official vendor page verified; package not downloaded |
| libwinpthread | https://packages.msys2.org/packages/mingw-w64-ucrt-x86_64-libwinpthread | Candidate x64 UCRT package; ABI must match consuming application; not downloaded |
| MTP | https://learn.microsoft.com/en-us/windows/win32/wpd_sdk/wpd-application-programming-interface | Windows WPD API and system drivers, not a separate binary bundle |

Do not treat these dependencies as model-specific engines or proof of working tablet service functions. Before inclusion verify architecture, version, license, hashes and signatures where available. No automatic workflows added. No release or deployment.