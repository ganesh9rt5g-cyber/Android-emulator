//
//  VMStatusView.swift
//  DroidBox-iOS
//

import SwiftUI

public struct VMStatusView: View {
    @EnvironmentObject private var viewModel: DroidBoxViewModel

    public var body: some View {
        List {
            Section("Runtime State") {
                LabeledContent("VM State", value: viewModel.vmState.description)
                LabeledContent("QEMU Linked", value: viewModel.engine.isEngineLinked ? "Yes" : "No")
                LabeledContent("Engine Version", value: viewModel.engine.engineVersion)
                LabeledContent("Available RAM", value: "\(viewModel.engine.availableMemoryMB()) MB")
            }

            Section("JIT / TXM Status") {
                LabeledContent("Debugger Attached", value: viewModel.jitStatus.isDebuggerAttached ? "Yes (P_TRACED)" : "No")
                Text(viewModel.jitStatus.summary)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if viewModel.jitStatus.requiresExternalJITHelper {
                    Text(viewModel.jitAuthorizer.stikDebugInstructions())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Guest Images") {
                LabeledContent("System Image", value: (viewModel.storageSnapshot?.systemImagePresent == true) ? "Present" : "Missing")
                LabeledContent("Userdata Disk", value: (viewModel.storageSnapshot?.userdataDiskPresent == true) ? "Present" : "Missing")
                if viewModel.storageSnapshot?.userdataDiskPresent == true {
                    LabeledContent("QCOW2 Header", value: (viewModel.storageSnapshot?.userdataDiskHeaderValid == true) ? "Valid" : "Invalid")
                }
            }

            if let error = viewModel.lastErrorMessage {
                Section("Last Error") {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("VM Status")
        .toolbar {
            Button("Refresh") { viewModel.refreshAllState() }
        }
    }
}
