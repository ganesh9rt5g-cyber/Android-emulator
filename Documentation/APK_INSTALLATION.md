# APK Import & Installation Pipeline

## End-to-End Flow
1. Tap **Import APK from Files** on the `APKs` tab (`APKImportView.swift`).
2. iOS `fileImporter` opens with `com.google.android.package-archive` / `.apk` support.
3. Security-scoped file is copied safely into `Documents/DroidBox/ImportedAPKs/`.
4. `APKMetadataParser` streams a **SHA-256** digest via `CryptoKit`, verifies the ZIP magic header (`PK\x03\x04`), scans the ZIP central directory for `AndroidManifest.xml`, `classes*.dex`, and native `lib/<abi>/` directories.
5. Staged APKs are flagged if `arm64-v8a` native libraries are missing.
6. When the Android guest is running with ADB loopback forwarding (`127.0.0.1:5555`), `GuestControlChannel` probes the socket before initiating transfer.
7. DroidBox **never** marks an APK as installed unless Android Package Manager explicitly confirms installation.

## Why Not Every APK Will Work
- **CPU ABI:** `armeabi-v7a` (32-bit) or `x86_64`-only native libraries will fail on an ARM64-only guest unless a translation layer exists.
- **Android API Level:** APKs with `minSdk` higher than the booted AOSP image (API 35/36) cannot install.
- **Google Play Services / Integrity:** Apps relying on GMS push notifications, Google Sign-In, Widevine L1 DRM, or Play Integrity checks generally crash or refuse to launch on pure AOSP.
- **Graphics Performance:** Software-rendered VirGL/ANGLE fallback limits heavy 3D games.
