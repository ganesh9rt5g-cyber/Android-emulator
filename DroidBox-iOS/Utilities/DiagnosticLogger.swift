//
//  DiagnosticLogger.swift
//  DroidBox-iOS
//

import Combine
import Foundation
import OSLog

public enum LogSeverity: String, Codable, CaseIterable {
    case info = "INFO"
    case warning = "WARN"
    case error = "ERROR"
}

public struct LogEntry: Identifiable, Equatable {
    public let id = UUID()
    public let timestamp: Date
    public let severity: LogSeverity
    public let category: String
    public let message: String
}

public final class DiagnosticLogger: ObservableObject {
    @Published public private(set) var entries: [LogEntry] = []

    private let osLogger = Logger(subsystem: "com.droidbox.ios", category: "runtime")
    private let maxEntries = 500
    private let lock = NSLock()

    public init() {
        log(.info, category: "Bootstrap", message: "DroidBox iOS initialized. QEMU linked: \(dbx_qemu_is_linked())")
    }

    public func log(_ severity: LogSeverity, category: String, message: String) {
        let entry = LogEntry(timestamp: Date(), severity: severity, category: category, message: message)

        switch severity {
        case .info: osLogger.info("[\(category, privacy: .public)] \(message, privacy: .public)")
        case .warning: osLogger.warning("[\(category, privacy: .public)] \(message, privacy: .public)")
        case .error: osLogger.error("[\(category, privacy: .public)] \(message, privacy: .public)")
        }

        DispatchQueue.main.async {
            self.lock.lock()
            self.entries.insert(entry, at: 0)
            if self.entries.count > self.maxEntries {
                self.entries.removeLast(self.entries.count - self.maxEntries)
            }
            self.lock.unlock()
        }
    }

    public func exportText() -> String {
        let formatter = ISO8601DateFormatter()
        return entries.reversed().map {
            "\(formatter.string(from: $0.timestamp)) [\($0.severity.rawValue)] [\($0.category)] \($0.message)"
        }.joined(separator: "\n")
    }

    public func clear() {
        DispatchQueue.main.async {
            self.entries.removeAll()
        }
    }
}
