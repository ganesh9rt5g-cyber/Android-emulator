# Beginner Build & Installation Guide (Windows 11 → macOS → iPhone 17 Pro)

## Can Windows 11 Build an iOS `.ipa` Directly?
**No.** Visual Studio, Android Studio, and WSL2 on Windows 11 **cannot** legally or technically compile native SwiftUI apps against Apple's iOS SDK or sign a real `.ipa` for iPhone 17 Pro. You need access to **macOS with Xcode** (a borrowed Mac, Mac mini, or rented cloud macOS CI runner like GitHub Actions `macos-15` / MacStadium).

---

## Part A: What You Can Do on Windows 11 Right Now
1. **Extract the ZIP:**
   - Right-click `DroidBox-iOS.zip` → **Extract All...** (or run in PowerShell):
     ```powershell
     Expand-Archive -Path .\DroidBox-iOS.zip -DestinationPath .\DroidBox-iOS-Extracted
     ```
2. **Run the Static Validator (requires Python 3 on Windows):**
   ```powershell
   cd .\DroidBox-iOS-Extracted\DroidBox-iOS
   python Scripts\validate_project.py
   ```
3. **Inspect all Swift/C code and docs** in VS Code.
4. **Download your legal AOSP ARM64 GSI image** on Windows (see `ANDROID_GUEST_SETUP.md`) and keep it ready to copy to your iPhone Files app later.
5. **Do NOT rename the ZIP to `.ipa`** — an unsigned renamed ZIP will fail to install and is not an app package.

---

## Part B: Build on macOS with Xcode (Required to Produce a Real App / IPA)
1. Copy the extracted `DroidBox-iOS/` folder to a Mac running Xcode 16+.
2. Open Terminal inside `DroidBox-iOS/` and run:
   ```bash
   chmod +x Scripts/*.sh
   ./Scripts/validate.sh
   ./Scripts/setup.sh
   ```
3. **(Optional / Required for real VM boot)** Build `QEMU.xcframework` for iOS ARM64:
   ```bash
   ./Scripts/build.sh --mode tci   # No JIT required (slow, App Store/standard sideload safe)
   # OR for JIT (requires StikDebug on iPhone 17 Pro):
   # ./Scripts/build.sh --mode jit
   ```
   After `QEMU.xcframework` is built and added to Xcode's **Frameworks, Libraries, and Embedded Content**, set `DROIDBOX_HAVE_LIBQEMU=1` under **Build Settings → Preprocessor Macros**.
4. Open the project in Xcode:
   ```bash
   open DroidBox-iOS.xcodeproj
   ```
5. In Xcode:
   - Select the `DroidBox-iOS` target → **Signing & Capabilities**.
   - Pick your Apple ID **Team** (free Personal Team or paid Apple Developer Account).
   - Change **Bundle Identifier** from `com.droidbox.ios.app` to something unique (e.g., `com.yourname.droidbox`).
   - Confirm **Increased Memory Limit** and **Extended Virtual Addressing** are enabled.
6. Connect your **iPhone 17 Pro** by USB, trust the computer, enable **Developer Mode** on iPhone (*Settings → Privacy & Security → Developer Mode*), select your iPhone in Xcode, and press **Run (⌘R)**.

---

## Part C: Exporting a Sideloadable `.ipa` (SideStore / AltStore)
1. In Xcode: **Product → Archive**.
2. In Organizer: **Distribute App → Custom → Debugging / Development** (preserves `get-task-allow` needed for JIT/StikDebug).
3. Export `DroidBox-iOS.ipa`.
4. Install on iPhone 17 Pro via **SideStore** or **AltStore** (free Apple IDs have a 3-app active limit and 7-day refresh window; paid Developer accounts last 1 year).
5. **For TCG JIT on iOS 26+ (TXM):** Install **StikDebug**, generate a pairing file once on Windows 11/macOS using `idevice_pair` / `iloader`, enable a local loopback VPN (e.g. `LocalDevVPN`), and attach JIT before booting Android.
