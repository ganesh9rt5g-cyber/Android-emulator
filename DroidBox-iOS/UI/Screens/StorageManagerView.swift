//
//  StorageManagerView.swift
//  DroidBox-iOS
//

import SwiftUI

public struct StorageManagerView: View {
    @EnvironmentObject private var viewModel: DroidBoxViewModel
    @State private var confirmDeleteDisk = false

    public var body: some View {
        List {
            Section("iPhone Available Storage") {
                if let snap = viewModel.storageSnapshot {
                    LabeledContent("Free Space", value: DroidBoxTheme.formatBytes(snap.freeDeviceBytes))
                    LabeledContent("System Image", value: snap.systemImagePresent ? DroidBoxTheme.formatBytes(snap.systemImageSizeBytes) : "Not Imported")
                    LabeledContent("Persistent Userdata Disk", value: snap.userdataDiskPresent ? DroidBoxTheme.formatBytes(snap.userdataDiskSizeBytes) : "Not Created")
                    if snap.userdataDiskPresent {
                        LabeledContent("QCOW2 Header Integrity", value: snap.userdataDiskHeaderValid ? "Valid (QFI)" : "Corrupted / Invalid")
                    }
                    LabeledContent("Staged APKs (\(snap.stagedAPKCount))", value: DroidBoxTheme.formatBytes(snap.stagedAPKTotalBytes))
                } else {
                    Text("Loading storage snapshot...")
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                Text("Files Path: On My iPhone > DroidBox iOS > DroidBox > Images")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            } header: {
                Text("Import Location")
            } footer: {
                Text("Persistent userdata is preserved across app restarts and updates. DroidBox never erases your Android disk on close.")
            }

            Section("Danger Zone") {
                Button(role: .destructive) {
                    confirmDeleteDisk = true
                } label: {
                    Label("Erase Persistent Android Data Disk", systemImage: "trash")
                }
                .disabled(viewModel.vmState.isActive || viewModel.storageSnapshot?.userdataDiskPresent != true)
            }
        }
        .navigationTitle("Storage")
        .toolbar {
            Button("Refresh") { viewModel.refreshAllState() }
        }
        .onAppear { viewModel.refreshAllState() }
        .confirmationDialog(
            "Erase Android Userdata Disk?",
            isPresented: $confirmDeleteDisk,
            titleVisibility: .visible
        ) {
            Button("Erase Persistent Disk", role: .destructive) {
                viewModel.deleteUserdataDisk()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes \(viewModel.configuration.diskImageFilename) and all Android apps and data stored inside it. This cannot be undone.")
        }
    }
}
