//
//  NetworkManager.swift
//  DroidBox-iOS
//
//  Monitors iOS host connectivity via NWPathMonitor without claiming guest
//  internet works merely because the iPhone itself is online.
//

import Combine
import Foundation
import Network

public final class NetworkManager: ObservableObject {
    @Published public private(set) var hostHasNetwork: Bool = false
    @Published public private(set) var hostInterfaceDescription: String = "Checking..."
    @Published public private(set) var guestNetworkVerified: Bool = false

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.droidbox.ios.network-monitor")

    public init() {
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.hostHasNetwork = (path.status == .satisfied)
                if path.usesInterfaceType(.wifi) {
                    self?.hostInterfaceDescription = "Wi-Fi"
                } else if path.usesInterfaceType(.cellular) {
                    self?.hostInterfaceDescription = "Cellular"
                } else if path.usesInterfaceType(.wiredEthernet) {
                    self?.hostInterfaceDescription = "Ethernet"
                } else {
                    self?.hostInterfaceDescription = path.status == .satisfied ? "Connected" : "No Host Connection"
                }
            }
        }
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }

    public func resetGuestVerification() {
        guestNetworkVerified = false
    }
}
