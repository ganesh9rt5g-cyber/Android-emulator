//
//  LogsView.swift
//  DroidBox-iOS
//

import SwiftUI

public struct LogsView: View {
    @EnvironmentObject private var logger: DiagnosticLogger
    @State private var searchText = ""

    private var filteredEntries: [LogEntry] {
        guard !searchText.isEmpty else { return logger.entries }
        return logger.entries.filter {
            $0.message.localizedCaseInsensitiveContains(searchText) ||
            $0.category.localizedCaseInsensitiveContains(searchText)
        }
    }

    public var body: some View {
        List {
            if filteredEntries.isEmpty {
                Text("No log entries match your filter.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(filteredEntries) { entry in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(entry.category)
                                .font(.caption.weight(.semibold))
                            Spacer()
                            Text(entry.severity.rawValue)
                                .font(.caption2.monospaced())
                                .foregroundStyle(color(for: entry.severity))
                        }
                        Text(entry.message)
                            .font(.caption.monospaced())
                            .foregroundStyle(.primary)
                            .textSelection(.enabled)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .searchable(text: $searchText, prompt: "Filter logs")
        .navigationTitle("Troubleshooting & Logs")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: logger.exportText(), subject: Text("DroidBox iOS Diagnostic Logs")) {
                    Image(systemName: "square.and.arrow.up")
                }
                Button("Clear") { logger.clear() }
            }
        }
    }

    private func color(for severity: LogSeverity) -> Color {
        switch severity {
        case .info: return .secondary
        case .warning: return .orange
        case .error: return .red
        }
    }
}
