# Test Plan & Honest Validation Report

> **Build Verification Label:** `XCODE BUILD NOT EXECUTED — REQUIRES MACOS/XCODE VERIFICATION`

## 1. Environment Limitations
Created and checked on **Debian GNU/Linux 12 (x86_64)** with Python 3.11.2, Node 22.24.0, GCC 12.2.0, and `bash`. No macOS, Xcode, iOS SDK, Swift compiler, or physical iPhone 17 Pro was connected.

## 2. Test Execution Matrix
| Test Case | Requirement | Status | Execution Notes |
| :--- | :--- | :--- | :--- |
| ZIP structure & directory layout | None | **EXECUTED** | Verified by `Scripts/validate_project.py` |
| `Info.plist` & `.entitlements` XML validity | Python `plistlib` | **EXECUTED** | Valid XML plist syntax |
| `Assets.xcassets` JSON validity | Python `json` | **EXECUTED** | Valid JSON descriptors |
| `project.pbxproj` UUID & file reference check | Python validator | **EXECUTED** | Every referenced source/resource file exists on disk |
| Shell script syntax check (`bash -n`) | `bash` | **EXECUTED** | Verified `setup.sh`, `build.sh`, `validate.sh` |
| Secret / private key leak scan | Python validator | **EXECUTED** | No `.p12`, `.mobileprovision`, tokens, or private keys |
| Open project in Xcode 16+ | **Requires Mac** | **NOT EXECUTED** | No macOS/Xcode available |
| Resolve dependencies & build `QEMU.xcframework` | **Requires Mac** | **NOT EXECUTED** | Cross-compilation requires iOS SDK |
| Swift & C compilation (`xcodebuild`) | **Requires Mac** | **NOT EXECUTED** | No `swiftc`/`clang` for iOS |
| App launch & onboarding on iOS | **Requires Mac / iPhone** | **NOT EXECUTED** | Requires signed app bundle |
| QEMU ARM64 engine init (`libqemu`) | **Requires Mac / iPhone** | **NOT EXECUTED** | Depends on built `QEMU.xcframework` |
| AOSP Android 15/16 guest boot | **Requires iPhone 17 Pro** | **NOT EXECUTED** | Requires real AOSP image + memory entitlement |
| TXM/JIT authorization via StikDebug | **Requires iPhone 17 Pro** | **NOT EXECUTED** | Requires physical iOS 26+ TXM device + pairing file |
| Touch input, virtual keyboard & Android nav | **Requires iPhone 17 Pro** | **NOT EXECUTED** | Requires booted guest QMP session |
| APK import, transfer & Android PM install | **Requires iPhone 17 Pro** | **NOT EXECUTED** | Requires booted guest ADB session |
| Persistent QCOW2 storage across restarts | **Requires iPhone 17 Pro** | **NOT EXECUTED** | Requires iOS sandbox filesystem test |
| Offline (`-nic none`) & Online (`libslirp`) | **Requires iPhone 17 Pro** | **NOT EXECUTED** | Requires booted guest + iOS BSD sockets |
| Graceful shutdown & restart | **Requires iPhone 17 Pro** | **NOT EXECUTED** | Requires booted QEMU instance |
| Error recovery (missing image/OOM/corrupt disk) | **Requires iPhone 17 Pro** | **NOT EXECUTED** | Unit-ready in Swift; not runtime-tested on iOS |

See `STATIC_VALIDATION.json` at the root of this ZIP for the exact automated validation output produced right before packaging.
