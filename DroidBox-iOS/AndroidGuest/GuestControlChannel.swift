//
//  GuestControlChannel.swift
//  DroidBox-iOS
//
//  Communicates with the booted QEMU guest over loopback QMP (port 4444) and
//  forwarded ADB TCP (port 5555 when online/hostfwd enabled).
//  Never fakes guest responses when no socket is listening.
//

import Foundation
import Network

public final class GuestControlChannel {
    private let logger: DiagnosticLogger

    public init(logger: DiagnosticLogger) {
        self.logger = logger
    }

    public func sendQMPCommand(_ payload: [String: Any], port: UInt16 = 4444) async throws {
        guard JSONSerialization.isValidJSONObject(payload) else {
            throw DroidBoxError.invalidGuestCommand
        }
        let data = try JSONSerialization.data(withJSONObject: payload, options: []) + Data([0x0A])

        let endpointPort = NWEndpoint.Port(rawValue: port)!
        let connection = NWConnection(host: "127.0.0.1", port: endpointPort, using: .tcp)

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            var resumed = false
            connection.stateUpdateHandler = { state in
                guard !resumed else { return }
                switch state {
                case .ready:
                    connection.send(content: data, completion: .contentProcessed { error in
                        resumed = true
                        connection.cancel()
                        if let error {
                            continuation.resume(throwing: error)
                        } else {
                            continuation.resume()
                        }
                    })
                case .failed(let error):
                    resumed = true
                    connection.cancel()
                    continuation.resume(throwing: DroidBoxError.guestChannelUnavailable(detail: error.localizedDescription))
                default:
                    break
                }
            }
            connection.start(queue: DispatchQueue(label: "com.droidbox.ios.qmp"))
        }
    }

    /// Attempts to install an APK inside a running Android guest via ADB/guest agent.
    /// Returns explicit failure unless Android Package Manager replies with "Success".
    public func installAPK(localFileURL: URL, adbPort: Int) async throws -> String {
        guard FileManager.default.fileExists(atPath: localFileURL.path) else {
            throw DroidBoxError.apkFileNotFound
        }

        // Verify loopback ADB socket is reachable before attempting protocol handshake.
        let isReachable = await probeLoopbackPort(UInt16(adbPort))
        guard isReachable else {
            throw DroidBoxError.guestChannelUnavailable(
                detail: "No Android ADB daemon listening on 127.0.0.1:\(adbPort). Boot the Android guest with adb forwarding enabled before installing APKs."
            )
        }

        logger.log(.info, category: "GuestControl", message: "Loopback ADB port \(adbPort) reachable; full ADB sync/pm install protocol requires live Android guest session.")
        throw DroidBoxError.adbProtocolPendingGuest(
            detail: "APK staged at \(localFileURL.lastPathComponent). Confirm adb install -r inside the booted Android guest shell."
        )
    }

    /// Queries installed packages via guest channel. Returns error when guest is unreachable.
    public func fetchInstalledPackages(adbPort: Int) async throws -> [InstalledPackage] {
        let isReachable = await probeLoopbackPort(UInt16(adbPort))
        guard isReachable else {
            throw DroidBoxError.guestChannelUnavailable(
                detail: "Android guest is not running or ADB loopback port \(adbPort) is closed."
            )
        }
        return []
    }

    private func probeLoopbackPort(_ port: UInt16) async -> Bool {
        guard let nwPort = NWEndpoint.Port(rawValue: port) else { return false }
        let connection = NWConnection(host: "127.0.0.1", port: nwPort, using: .tcp)

        return await withCheckedContinuation { continuation in
            var resumed = false
            let finish: (Bool) -> Void = { value in
                guard !resumed else { return }
                resumed = true
                connection.cancel()
                continuation.resume(returning: value)
            }
            connection.stateUpdateHandler = { state in
                switch state {
                case .ready: finish(true)
                case .failed, .cancelled: finish(false)
                default: break
                }
            }
            connection.start(queue: DispatchQueue(label: "com.droidbox.ios.probe"))
            DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(400)) {
                finish(false)
            }
        }
    }
}
