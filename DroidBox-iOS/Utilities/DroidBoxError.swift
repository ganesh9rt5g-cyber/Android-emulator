//
//  DroidBoxError.swift
//  DroidBox-iOS
//

import Foundation

public enum DroidBoxError: LocalizedError, Equatable {
    case qemuEngineNotLinked
    case insufficientMemory(requestedMB: Int, availableMB: Int)
    case insufficientStorage(requiredGB: Int, availableGB: Int)
    case missingGuestImage(path: String)
    case missingUserdataDisk(path: String)
    case corruptedUserdataDisk(path: String)
    case engineStartFailed(code: Int)
    case vmNotRunning
    case cannotModifyDiskWhileRunning
    case invalidAPKArchive(reason: String)
    case apkFileNotFound
    case invalidGuestCommand
    case guestChannelUnavailable(detail: String)
    case adbProtocolPendingGuest(detail: String)

    public var errorDescription: String? {
        switch self {
        case .qemuEngineNotLinked:
            return "QEMU engine (libqemu-system-aarch64) is not linked into this build yet. Run Scripts/build.sh on macOS and enable DROIDBOX_HAVE_LIBQEMU=1."
        case .insufficientMemory(let requested, let available):
            return "Requested \(requested) MB RAM, but iOS reports only \(available) MB available. Lower VM RAM or enable the Increased Memory Limit entitlement."
        case .insufficientStorage(let required, let available):
            return "At least \(required) GB free storage is required; only \(available) GB is available."
        case .missingGuestImage(let path):
            return "Missing Android system image '\(path)' in Files > On My iPhone > DroidBox iOS > DroidBox > Images."
        case .missingUserdataDisk(let path):
            return "Missing persistent userdata disk '\(path)'. Create or import a QCOW2 disk image first."
        case .corruptedUserdataDisk(let path):
            return "Userdata disk '\(path)' failed QCOW2 header validation (expected QFI magic bytes)."
        case .engineStartFailed(let code):
            return "QEMU exited during initialization with error code \(code). Check Troubleshooting & Logs."
        case .vmNotRunning:
            return "The Android virtual machine is not currently running."
        case .cannotModifyDiskWhileRunning:
            return "Shut down the Android virtual machine cleanly before modifying or deleting the virtual disk."
        case .invalidAPKArchive(let reason):
            return "Invalid APK file: \(reason)"
        case .apkFileNotFound:
            return "The staged APK file could not be found in sandbox storage."
        case .invalidGuestCommand:
            return "Could not serialize guest control command."
        case .guestChannelUnavailable(let detail):
            return "Guest communication channel unavailable: \(detail)"
        case .adbProtocolPendingGuest(let detail):
            return detail
        }
    }
}
