//
//  NetworkMode.swift
//  DroidBox-iOS
//

import Foundation

public enum NetworkMode: String, CaseIterable, Codable, Identifiable {
    case offline = "offline"
    case onlineSlirp = "online_slirp"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .offline:
            return "Offline Mode"
        case .onlineSlirp:
            return "Online Mode (User-Space NAT / libslirp)"
        }
    }

    public var shortDescription: String {
        switch self {
        case .offline:
            return "Passes -nic none to QEMU. Guest has no external network interface. Previously installed offline APKs continue using persistent storage."
        case .onlineSlirp:
            return "Uses libslirp user-mode NAT over standard iOS BSD sockets (TCP/UDP/DNS). No Network Extension entitlement required, but ICMP ping is blocked by iOS sandbox."
        }
    }
}
