//
//  VMState.swift
//  DroidBox-iOS
//

import Foundation

public enum VMState: Equatable, CustomStringConvertible {
    case stopped
    case validatingPrerequisites
    case awaitingJITAuthorization
    case booting
    case running
    case shuttingDown
    case failed(reason: String)

    public var description: String {
        switch self {
        case .stopped:
            return "Stopped"
        case .validatingPrerequisites:
            return "Validating Prerequisites"
        case .awaitingJITAuthorization:
            return "Awaiting JIT Authorization"
        case .booting:
            return "Booting Android Guest"
        case .running:
            return "Running"
        case .shuttingDown:
            return "Shutting Down"
        case .failed(let reason):
            return "Failed: \(reason)"
        }
    }

    public var isActive: Bool {
        switch self {
        case .booting, .running, .shuttingDown:
            return true
        default:
            return false
        }
    }
}

public enum ExecutionBackend: String, CaseIterable, Codable, Identifiable {
    case tci = "tci"
    case tcgJIT = "tcg_jit"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .tci:
            return "TCI Interpreter (No JIT)"
        case .tcgJIT:
            return "TCG JIT (Debugger Required)"
        }
    }

    public var summary: String {
        switch self {
        case .tci:
            return "Works without JIT or StikDebug. Safe for standard sideloading, but significantly slower."
        case .tcgJIT:
            return "Faster ARM64 dynamic translation. On iOS 26+ TXM devices (iPhone 17 Pro), requires StikDebug or Xcode debugger authorization."
        }
    }
}
