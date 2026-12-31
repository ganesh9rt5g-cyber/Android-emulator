# Architecture & Technical Feasibility Audit

## 1. Environment Inspection (Creation Host)
The project archive was generated and statically checked on:
- **OS:** Debian GNU/Linux 12 (`bookworm`), `x86_64`, gVisor kernel `4.19.0-gvisor`
- **Available:** Node `v22.24.0`, npm `10.9.9`, Python `3.11.2`, GCC `12.2.0`, Git `2.34.1`, `unzip`
- **Missing:** `xcodebuild`, `swift`, `swiftc`, `clang` (Apple toolchain), `plutil`, `qemu-system-aarch64`, iOS SDK, Apple signing certificates

**Conclusion:** This environment cannot compile iOS binaries, link `QEMU.xcframework`, or sign an `.ipa`. It *can* author, organize, cross-reference, and statically validate the complete Xcode project source tree.

## 2. iOS Virtualization & Platform Constraints (iPhone 17 Pro / iOS 26+)
| Constraint | Technical Reality | DroidBox iOS Mitigation |
| :--- | :--- | :--- |
| **Hardware Virtualization** | `Hypervisor.framework` and `/dev/kvm` do **not** exist on iOS. | Emulation via QEMU TCG (`aarch64-softmmu`). Do **not** claim hardware acceleration. |
| **JIT & TXM** | Apple's Trusted Execution Monitor (TXM) blocks unsigned executable pages even with `get-task-allow`, unless an authorized debugger touches each 16 KB page first. | Dual backend: **TCI** (no JIT, slower, works everywhere) or **TCG JIT** (requires `StikDebug` + pairing file + loopback VPN, or Xcode debugger). |
| **Memory Limits** | Default iOS jetstream/jetsam limits kill apps allocating > ~1.5–2.0 GB RAM. | Enables `com.apple.developer.kernel.increased-memory-limit` and `extended-virtual-addressing` entitlements; checks `os_proc_available_memory()` before boot. |
| **Background Execution** | iOS suspends VM threads and sockets shortly after leaving the foreground. | Graceful ACPI/QMP shutdown hooks and persistent QCOW2 disk flushing; no false background uptime claims. |
| **App Sandboxing** | No root, no raw ICMP sockets, no `vmnet` bridged interfaces, no kernel extensions. | Online mode uses user-space NAT (`libslirp 4.9.9`) over normal BSD sockets. Offline mode passes `-nic none`. |

## 3. Modular Layer Architecture
```
SwiftUI Interface (UI/Screens/*, 12 screens)
        ↓
State & Coordination (ViewModels/DroidBoxViewModel.swift)
        ↓
Domain Services
 ├── Virtualization/   (QEMUArm64Engine, VMConfiguration, JITAuthorizer, QEMUBridge.h/.c)
 ├── AndroidGuest/     (AndroidGuestProfile, GuestControlChannel, GuestInputController, GuestDisplaySurface)
 ├── APKManager/       (APKMetadataParser, APKImportService, InstalledPackage)
 ├── Networking/       (NetworkMode, NetworkManager via NWPathMonitor)
 ├── Storage/          (StorageManager with QCOW2 magic check & free-space gate)
 └── Utilities/        (DiagnosticLogger via OSLog, DroidBoxError)
```

## 4. Honest Unlinked Guard
`QEMUBridge.c` compiles cleanly inside Xcode *before* `QEMU.xcframework` is built by setting `DROIDBOX_HAVE_LIBQEMU=0`. Calling `startAndroidVM()` returns `DBX_ERR_ENGINE_NOT_LINKED` and displays a clear error instead of faking a booted Android screen.
