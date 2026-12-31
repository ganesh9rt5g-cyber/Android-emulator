//
//  StartAndroidView.swift
//  DroidBox-iOS
//

import SwiftUI

public struct StartAndroidView: View {
    @EnvironmentObject private var viewModel: DroidBoxViewModel

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Pre-Flight Checks")
                        .font(.headline)
                    CheckRow(title: "QEMU Native Library (libqemu-system-aarch64)", passed: viewModel.engine.isEngineLinked)
                    CheckRow(title: "AOSP System Image Present", passed: viewModel.storageSnapshot?.systemImagePresent == true)
                    CheckRow(title: "Persistent Userdata Disk Present", passed: viewModel.storageSnapshot?.userdataDiskPresent == true)
                    CheckRow(title: "Execution Backend Ready", passed: viewModel.configuration.executionBackend == .tci || viewModel.jitStatus.isDebuggerAttached)
                }
                .droidBoxCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Active Launch Command")
                        .font(.headline)
                    let sysURL = viewModel.storageManager.systemImageURL(for: viewModel.configuration)
                    let dataURL = viewModel.storageManager.userdataDiskURL(for: viewModel.configuration)
                    let cmd = viewModel.configuration.buildQEMUArguments(
                        systemImageURL: sysURL,
                        userdataDiskURL: dataURL,
                        firmwareURL: viewModel.storageManager.firmwareURL()
                    ).joined(separator: " ")

                    Text(cmd)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                        .foregroundStyle(.secondary)
                }
                .droidBoxCard()

                if let error = viewModel.lastErrorMessage {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Cannot Boot Guest")
                            .font(.headline)
                            .foregroundStyle(.red)
                        Text(error)
                            .font(.subheadline)
                    }
                    .droidBoxCard()
                }

                HStack(spacing: 12) {
                    Button {
                        viewModel.startAndroidVM()
                    } label: {
                        Text("Launch Android VM")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(DroidBoxTheme.accent)
                    .disabled(viewModel.vmState.isActive)

                    Button(role: .destructive) {
                        viewModel.requestShutdown()
                    } label: {
                        Text("Shutdown")
                            .padding(.vertical, 12)
                            .padding(.horizontal, 16)
                    }
                    .buttonStyle(.bordered)
                    .disabled(!viewModel.vmState.isActive)
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Start Android")
        .onAppear { viewModel.refreshAllState() }
    }
}

private struct CheckRow: View {
    let title: String
    let passed: Bool

    var body: some View {
        HStack {
            Image(systemName: passed ? "checkmark.circle.fill" : "xmark.circle")
                .foregroundStyle(passed ? .green : .orange)
            Text(title).font(.subheadline)
            Spacer()
            Text(passed ? "Ready" : "Pending")
                .font(.caption.weight(.medium))
                .foregroundStyle(passed ? .green : .secondary)
        }
    }
}
