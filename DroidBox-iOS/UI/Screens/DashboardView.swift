//
//  DashboardView.swift
//  DroidBox-iOS
//

import SwiftUI

public struct DashboardView: View {
    @EnvironmentObject private var viewModel: DroidBoxViewModel

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("VM Status")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text(viewModel.vmState.description)
                        .font(.title2.bold())

                    Text(viewModel.engine.isEngineLinked
                         ? "libqemu-system-aarch64 linked and ready for boot validation."
                         : "QEMU native library not linked in this build yet. Run Scripts/build.sh on macOS before booting Android.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    NavigationLink {
                        StartAndroidView()
                    } label: {
                        Label("Start Android", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(DroidBoxTheme.accent)
                    .padding(.top, 4)
                }
                .droidBoxCard()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Configuration Summary")
                        .font(.headline)
                    MetricRow(label: "Guest Profile", value: viewModel.activeProfile.name)
                    MetricRow(label: "Execution Mode", value: viewModel.configuration.executionBackend.title)
                    MetricRow(label: "Allocated RAM", value: "\(viewModel.configuration.memoryMB) MB")
                    MetricRow(label: "CPU Cores", value: "\(viewModel.configuration.cpuCores)")
                    MetricRow(label: "Network Mode", value: viewModel.configuration.networkMode.displayName)
                    MetricRow(label: "Staged APKs", value: "\(viewModel.stagedAPKs.count)")
                }
                .droidBoxCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Quick Actions")
                        .font(.headline)
                    NavigationLink("Inspect VM Status & Diagnostics") { VMStatusView() }
                    Divider()
                    NavigationLink("Installed Android Apps") { InstalledAppsView() }
                    Divider()
                    NavigationLink("Network Mode Settings") { NetworkSettingsView() }
                    Divider()
                    NavigationLink("Troubleshooting & Logs") { LogsView() }
                }
                .droidBoxCard()
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("DroidBox iOS")
        .onAppear { viewModel.refreshAllState() }
    }
}

private struct MetricRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label).font(.subheadline).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.subheadline.monospacedDigit().weight(.medium))
                .multilineTextAlignment(.trailing)
        }
    }
}
