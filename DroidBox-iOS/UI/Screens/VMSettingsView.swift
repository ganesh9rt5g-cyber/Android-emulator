//
//  VMSettingsView.swift
//  DroidBox-iOS
//

import SwiftUI

public struct VMSettingsView: View {
    @EnvironmentObject private var viewModel: DroidBoxViewModel

    public var body: some View {
        Form {
            Section("Guest Profile") {
                Picker("Android Target", selection: $viewModel.configuration.profileId) {
                    ForEach(AndroidGuestProfile.supportedProfiles) { profile in
                        Text(profile.name).tag(profile.id)
                    }
                }
                Text(viewModel.activeProfile.notes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Compute & Memory") {
                Stepper("CPU Cores: \(viewModel.configuration.cpuCores)", value: $viewModel.configuration.cpuCores, in: 1...4)
                Stepper("Memory: \(viewModel.configuration.memoryMB) MB", value: $viewModel.configuration.memoryMB, in: 1024...6144, step: 512)
                let availMB = viewModel.engine.availableMemoryMB()
                if availMB > 0 {
                    LabeledContent("iOS Available Headroom", value: "\(availMB) MB")
                }
            }

            Section("Execution Engine") {
                Picker("Backend", selection: $viewModel.configuration.executionBackend) {
                    ForEach(ExecutionBackend.allCases) { backend in
                        Text(backend.title).tag(backend)
                    }
                }
                Text(viewModel.configuration.executionBackend.summary)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("Display & Input") {
                Toggle("VirtIO Keyboard & Touch Tablet", isOn: $viewModel.configuration.enableVirtioInput)
                Toggle("Serial Boot Console Log", isOn: $viewModel.configuration.enableSerialConsole)
                LabeledContent("Resolution", value: "\(viewModel.configuration.displayWidth) x \(viewModel.configuration.displayHeight)")
            }

            Section {
                Button("Save Configuration") {
                    viewModel.saveConfiguration()
                }
                .disabled(viewModel.vmState.isActive)
            }
        }
        .navigationTitle("VM Settings")
    }
}
