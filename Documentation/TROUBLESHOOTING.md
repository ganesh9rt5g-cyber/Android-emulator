# Troubleshooting & Diagnostics

## 1. "QEMU engine (libqemu-system-aarch64) is not linked yet"
- **Cause:** Default Xcode project builds with `DROIDBOX_HAVE_LIBQEMU=0` so it opens and compiles cleanly before cross-compiling QEMU on macOS.
- **Fix:** Run `./Scripts/setup.sh` and `./Scripts/build.sh --mode tci` on macOS, embed `Frameworks/QEMU.xcframework`, and set `DROIDBOX_HAVE_LIBQEMU=1`.

## 2. TCG JIT Crashes or Refuses to Start on iPhone 17 Pro (iOS 26+)
- **Cause:** Apple's Trusted Execution Monitor (TXM) blocks executable memory pages unless authorized by an attached debugger.
- **Fix:** Switch VM Settings → Execution Backend to **TCI Interpreter (No JIT)**, **or** attach Xcode / `StikDebug` (requires `get-task-allow`, a pairing file, and a local loopback VPN).

## 3. App Killed Immediately During Android Boot (Jetsam / OOM)
- **Cause:** Guest RAM allocation exceeds iOS's per-process limit.
- **Fix:** Enable **Increased Memory Limit** and **Extended Virtual Addressing** in Xcode Signing & Capabilities, and keep VM RAM at `2048 MB`–`3072 MB` on iPhone 17 Pro.

## 4. `ping` Fails in Online Mode
- **Cause:** iOS blocks raw ICMP sockets for ordinary apps.
- **Fix:** Test DNS/TCP using HTTP/HTTPS inside Android instead of ICMP `ping`.

## 5. APK Fails Validation or Installation
- **Cause:** Corrupted archive, non-APK file, missing `AndroidManifest.xml`, wrong ABI (`x86`/`armeabi-v7a` only), or guest ADB daemon not running on `127.0.0.1:5555`.
- **Fix:** Export diagnostic logs from **Troubleshooting & Logs** and verify SHA-256 and detected ABIs on the `APKs` tab.
