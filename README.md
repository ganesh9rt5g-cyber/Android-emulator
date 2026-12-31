# DroidBox iOS

> **Build Status:** `XCODE BUILD NOT EXECUTED — REQUIRES MACOS/XCODE VERIFICATION`  
> This archive was generated and statically validated on Linux x86_64 (`Debian GNU/Linux 12`). No macOS, Xcode, Swift compiler, or Apple code-signing credentials were available in the build environment.

DroidBox iOS is a modular SwiftUI + C bridge Xcode project engineered to run a local ARM64 Android operating system (AOSP Generic System Image) on iPhone using **QEMU** (`libqemu-system-aarch64`).

It contains **zero** fake virtualization layers, **zero** cloud streaming, **zero** remote desktop shortcuts, and **zero** simulated "Android Running" states.

## Quick Navigation
- **Windows 11 users:** Start with [`Documentation/BUILD_GUIDE.md`](Documentation/BUILD_GUIDE.md) — clearly separates what works on Windows 11 from what requires macOS/Xcode.
- **Architecture & iOS Constraints:** [`Documentation/ARCHITECTURE.md`](Documentation/ARCHITECTURE.md)
- **Dependencies & Build Flags:** [`Dependencies/README.md`](Dependencies/README.md)
- **Android Guest Image Setup:** [`Documentation/ANDROID_GUEST_SETUP.md`](Documentation/ANDROID_GUEST_SETUP.md)
- **Offline & Online Networking:** [`Documentation/NETWORKING.md`](Documentation/NETWORKING.md)
- **APK Import & Installation:** [`Documentation/APK_INSTALLATION.md`](Documentation/APK_INSTALLATION.md)
- **Troubleshooting:** [`Documentation/TROUBLESHOOTING.md`](Documentation/TROUBLESHOOTING.md)
- **Testing Matrix & Static Validation:** [`Documentation/TEST_REPORT.md`](Documentation/TEST_REPORT.md)
- **Open-Source Licenses:** [`Documentation/LICENSES.md`](Documentation/LICENSES.md)

## Honest Status of Key Features
| Component | Status in This ZIP | Notes |
| :--- | :--- | :--- |
| SwiftUI 12-Screen App & MVVM | Implemented | Requires Xcode on macOS to compile |
| `QEMUBridge.h` / `QEMUBridge.c` | Implemented | Guarded by `DROIDBOX_HAVE_LIBQEMU=0` until `Scripts/build.sh` builds `QEMU.xcframework` on macOS |
| `libqemu-system-aarch64` binary | Not bundled | Build reproducibly via `Scripts/setup.sh` + `Scripts/build.sh` on macOS (source-build avoids unverified third-party binaries) |
| AOSP Android 15/16 ARM64 GSI | Not bundled | Obtain legally from Android Developers GSI releases (no proprietary GMS redistributed) |
| Signed `.ipa` for iPhone 17 Pro | Not created | Requires macOS + Xcode + Apple Developer signing team |
| APK ZIP/Manifest/ABI Validator | Implemented | Uses native `CryptoKit` + ZIP central directory parser |
| Persistent QCOW2 Storage Manager | Implemented | Validates `QFI\xfb` magic bytes + free space + safe wipe dialog |
| Offline & Online (libslirp) Modes | Configured | `-nic none` vs `-netdev user` (TCP/UDP/DNS only; ICMP blocked by iOS sandbox) |
