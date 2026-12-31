//
//  InstalledAppsView.swift
//  DroidBox-iOS
//

import SwiftUI

public struct InstalledAppsView: View {
    @EnvironmentObject private var viewModel: DroidBoxViewModel

    public var body: some View {
        List {
            if let error = viewModel.installedAppsError {
                Section("Guest Query Unavailable") {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } else if viewModel.installedPackages.isEmpty {
                Section {
                    Text("No installed packages returned from Android Package Manager. Boot the guest with ADB loopback forwarding enabled and tap Refresh.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } else {
                Section("Android Packages (\(viewModel.installedPackages.count))") {
                    ForEach(viewModel.installedPackages) { pkg in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(pkg.displayName).font(.headline)
                            Text("\(pkg.packageName) · v\(pkg.versionName) (\(pkg.abi))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Installed Apps")
        .toolbar {
            Button("Refresh") {
                Task { await viewModel.refreshInstalledPackages() }
            }
        }
        .task {
            await viewModel.refreshInstalledPackages()
        }
    }
}
