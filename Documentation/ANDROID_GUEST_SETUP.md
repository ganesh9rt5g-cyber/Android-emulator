# Android Guest Setup (AOSP ARM64)

## Legal Source Policy
DroidBox iOS does **not** bundle Android system images, Google Play Store, Google Play Services (GMS), or proprietary OEM firmware. Obtain guest images legally from official sources:

- **Android GSI Hub:** `https://developer.android.com/topic/generic-system-image/releases`
- **Android 15 GSI Notes:** `https://developer.android.com/about/versions/15/gsi-release-notes`
- **Android 16 GSI Notes:** `https://developer.android.com/about/versions/16/gsi-release-notes`
- **AOSP Source:** `https://source.android.com/`

## AOSP vs. Google Play Compatibility
| Feature | Pure AOSP ARM64 | Google Play / GMS Certified Device |
| :--- | :--- | :--- |
| License | Apache-2.0 / GPLv2 (free to build & inspect) | Proprietary license required from Google |
| Open-source / standalone APKs | Supported (if `arm64-v8a` or pure DEX) | Supported |
| Google Play Store / Sign-in | Not included | Included |
| Banking / DRM / Play Integrity apps | Generally blocked | Supported on certified hardware |

## Placing Files on Your iPhone
After building and installing DroidBox iOS, copy these files into the **Files** app at:
`On My iPhone → DroidBox iOS → DroidBox → Images\`
- `aosp_arm64_system.img` (read-only raw system image)
- `android_userdata.qcow2` (persistent read-write disk; create on Mac with `qemu-img create -f qcow2 android_userdata.qcow2 8G`)
- `QEMU_EFI.fd` (optional ARM64 UEFI firmware image, if booting UEFI-based builds)

## Storage Safety
DroidBox iOS validates QCOW2 magic bytes (`QFI\xfb`) before reporting the disk as healthy, checks available device space before boot, and **never** erases `android_userdata.qcow2` when the app closes or restarts.
