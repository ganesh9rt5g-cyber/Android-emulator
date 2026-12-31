# Dependencies & Verified Upstream Versions

All versions below were verified against official upstream sources. No random precompiled binaries or unverified third-party SDKs are bundled in this archive.

| Dependency | Verified Version | Official Source URL | License | Role |
| :--- | :--- | :--- | :--- | :--- |
| **QEMU** (upstream reference) | `11.2.0` (Dec 16, 2026) | `https://www.qemu.org/` | GPL-2.0-only | ARM64 system emulation architecture reference |
| **utmapp/qemu** (iOS host fork) | Tracks upstream QEMU | `https://github.com/utmapp/qemu` | GPL-2.0-only | Required iOS host patches, coroutine backend, and TCI/JIT integration |
| **utmapp/UTM** (reference app) | Active release line | `https://github.com/utmapp/UTM` | Apache-2.0 (UI) / GPL-2.0 (QEMU) | Reference iOS `QEMU` build & packaging patterns |
| **libslirp** | `4.9.9` | `https://gitlab.freedesktop.org/slirp/libslirp/-/archive/v4.9.9/libslirp-v4.9.9.tar.bz2` | BSD-3-Clause | User-space NAT networking (`-netdev user`) |
| **Pixman** | `0.46.4` | `https://www.cairographics.org/releases/` | MIT | Software pixel manipulation library required by QEMU |
| **GLib** | `2.86.5` (or `2.88.x`) | `https://gitlab.gnome.org/GNOME/glib` | LGPL-2.1-or-later | Event loop & utility runtime required by QEMU |
| **AOSP ARM64 GSI** | Android 15 / 16 | `https://developer.android.com/topic/generic-system-image/releases` | Apache-2.0 / GPLv2 | Guest Android OS image (user-supplied, no GMS) |

## Required macOS Build Host Tools (Not Available on Windows 11)
- macOS Sequoia / Tahoe (Apple Silicon Mac strongly recommended)
- Xcode 16+ with iOS SDK installed
- Homebrew packages: `meson`, `ninja`, `pkg-config`, `python3`, `gettext`, `autoconf`, `automake`, `libtool`, `cmake`

## Key QEMU Configure Flags for iOS (`aarch64-softmmu`)
```bash
./configure \
  --target-list=aarch64-softmmu \
  --host=aarch64-apple-ios \
  --enable-tcg-interpreter \   # Use for no-JIT (TCI) builds
  --enable-slirp \             # Links libslirp 4.9.9 for Online Mode
  --disable-kvm \              # Unavailable on iOS
  --disable-hvf \              # Hypervisor.framework is macOS-only
  --disable-xen \
  --disable-gtk \
  --disable-sdl \
  --disable-vnc-sasl \
  --disable-docs \
  --disable-tests
```
Note: For JIT-enabled builds (requiring `StikDebug`/Xcode debugger on iOS 26+ TXM devices), omit `--enable-tcg-interpreter` and apply the iOS executable-region reservation patches from `utmapp/qemu`.

## Zero Extra Swift Package Dependencies
The SwiftUI app layer uses only Apple system frameworks (`SwiftUI`, `Foundation`, `Network`, `CryptoKit`, `UniformTypeIdentifiers`, `OSLog`, `CoreGraphics`, `Combine`). This eliminates Swift Package Manager resolution failures and supply-chain risk.
