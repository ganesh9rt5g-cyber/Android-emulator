//
//  NetworkSettingsView.swift
//  DroidBox-iOS
//

import SwiftUI

public struct NetworkSettingsView: View {
    @EnvironmentObject private var viewModel: DroidBoxViewModel
    @EnvironmentObject private var networkManager: NetworkManager

    public var body: some View {
        Form {
            Section("Host Connectivity (iPhone)") {
                LabeledContent("Host Interface", value: networkManager.hostInterfaceDescription)
                LabeledContent("Guest Internet Verified", value: networkManager.guestNetworkVerified ? "Yes" : "No (Guest Not Running)")
            }

            Section {
                Picker("Guest Network Mode", selection: $viewModel.configuration.networkMode) {
                    ForEach(NetworkMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .onChange(of: viewModel.configuration.networkMode) { _, _ in
                    viewModel.saveConfiguration()
                }

                Text(viewModel.configuration.networkMode.shortDescription)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Mode Selection")
            } footer: {
                Text("Changing network mode takes effect on the next VM boot.")
            }

            if viewModel.configuration.networkMode == .onlineSlirp {
                Section("User-Space NAT (libslirp) Details") {
                    LabeledContent("QEMU Netdev", value: "-netdev user,id=net0")
                    LabeledContent("Guest NIC", value: "virtio-net-pci")
                    LabeledContent("ADB Loopback Forward", value: "127.0.0.1:\(viewModel.configuration.adbLoopbackPort) -> :5555")
                    Text("iOS Sandbox Note: libslirp relays TCP/UDP/DNS over standard BSD sockets without Network Extension entitlements. Raw ICMP ping is blocked by iOS, and backgrounding the app suspends guest sockets.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Network Mode")
    }
}
