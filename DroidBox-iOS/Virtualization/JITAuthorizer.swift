//
//  JITAuthorizer.swift
//  DroidBox-iOS
//
//  Detects debugger-attached JIT eligibility and documents iOS 26+ TXM
//  (Trusted Execution Monitor) constraints. Does NOT attempt to bypass iOS
//  code signing or private entitlements.
//

import Foundation

public struct JITStatus: Equatable {
    public let isDebuggerAttached: Bool
    public let availableMemoryMB: Int
    public let requiresExternalJITHelper: Bool
    public let summary: String
}

public final class JITAuthorizer {
    public init() {}

    public func inspectStatus() -> JITStatus {
        let traced = dbx_process_is_traced()
        let availBytes = dbx_available_memory_bytes()
        let availMB = Int(availBytes / (1024 * 1024))

        if traced {
            return JITStatus(
                isDebuggerAttached: true,
                availableMemoryMB: availMB,
                requiresExternalJITHelper: false,
                summary: "Debugger session detected (P_TRACED). On TXM devices (iPhone 17 Pro / iOS 26+), pages must still be authorized by the debugger before execution."
            )
        } else {
            return JITStatus(
                isDebuggerAttached: false,
                availableMemoryMB: availMB,
                requiresExternalJITHelper: true,
                summary: "No debugger attached. TCG JIT is blocked by iOS code signing / TXM. Attach Xcode or StikDebug (with pairing file + loopback VPN), or switch to TCI interpreter mode."
            )
        }
    }

    /// Deep-link URL hint for user-initiated StikDebug authorization on supported iOS devices.
    /// DroidBox never silently launches external apps or claims authorization succeeded until P_TRACED is true.
    public func stikDebugInstructions() -> String {
        return """
        To enable JIT on iOS 26+ (iPhone 17 Pro / TXM):
        1. Install DroidBox iOS with a personal Team or SideStore/AltStore certificate preserving get-task-allow.
        2. Generate a device pairing file once on Windows 11 or macOS (idevice_pair / iloader).
        3. Enable a local loopback VPN (e.g., LocalDevVPN) and open StikDebug to authorize DroidBox's reserved JIT pages.
        4. Return to DroidBox and confirm status changes to Debugger Attached.
        """
    }
}
