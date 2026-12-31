//
//  APKImportView.swift
//  DroidBox-iOS
//

import SwiftUI
import UniformTypeIdentifiers

public struct APKImportView: View {
    @EnvironmentObject private var viewModel: DroidBoxViewModel
    @State private var showFileImporter = false

    private var apkUTType: UTType {
        UTType(filenameExtension: "apk") ?? .zip
    }

    public var body: some View {
        List {
            Section {
                Button {
                    showFileImporter = true
                } label: {
                    Label("Import APK from Files", systemImage: "doc.badge.plus")
                        .font(.headline)
                }

                statusView
            } header: {
                Text("Import Pipeline")
            } footer: {
                Text("APK files are validated for ZIP header, AndroidManifest.xml, classes.dex, and ABI compatibility. Apps requiring Google Play Services, Widevine DRM, or Play Integrity may not function on AOSP.")
            }

            Section("Staged APKs (\(viewModel.stagedAPKs.count))") {
                if viewModel.stagedAPKs.isEmpty {
                    Text("No APK files imported yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(viewModel.stagedAPKs) { apk in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(apk.fileName).font(.headline)
                            Text("\(DroidBoxTheme.formatBytes(apk.fileSizeBytes)) · ABIs: \(apk.detectedABIs.isEmpty ? "Universal/DEX" : apk.detectedABIs.joined(separator: ", "))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("SHA-256: \(apk.sha256.prefix(24))...")
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)

                            if !apk.isArm64Compatible {
                                Text("Warning: arm64-v8a native library not found in this APK.")
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                            }

                            HStack {
                                Button("Install in Guest") {
                                    viewModel.installStagedAPK(apk)
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)

                                Spacer()

                                Button("Remove", role: .destructive) {
                                    viewModel.removeStagedAPK(apk)
                                }
                                .controlSize(.small)
                            }
                            .padding(.top, 4)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("APK Import")
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [apkUTType, .zip],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    viewModel.handleImportedAPK(url: url)
                }
            case .failure(let error):
                viewModel.apkInstallStatus = .failed(message: error.localizedDescription)
            }
        }
    }

    @ViewBuilder
    private var statusView: some View {
        switch viewModel.apkInstallStatus {
        case .idle:
            EmptyView()
        case .validating:
            Label("Validating APK archive structure...", systemImage: "hourglass")
                .font(.footnote)
        case .staged(let metadata):
            Text("Staged \(metadata.fileName). Ready to transfer when Android guest is booted.")
                .font(.footnote)
                .foregroundStyle(.green)
        case .transferring(let progress):
            ProgressView("Transferring to Android guest...", value: progress, total: 1.0)
        case .awaitingAndroidPM:
            Text("Awaiting confirmation from Android Package Manager...")
                .font(.footnote)
        case .installed(let pkg):
            Text("Confirmed installed by Android PM: \(pkg)")
                .font(.footnote)
                .foregroundStyle(.green)
        case .failed(let message):
            Text(message)
                .font(.footnote)
                .foregroundStyle(.red)
        }
    }
}
