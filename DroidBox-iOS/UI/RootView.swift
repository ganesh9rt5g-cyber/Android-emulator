//
//  RootView.swift
//  DroidBox-iOS
//

import SwiftUI

public struct RootView: View {
    @EnvironmentObject private var viewModel: DroidBoxViewModel

    public var body: some View {
        if !viewModel.hasCompletedOnboarding {
            OnboardingView()
        } else {
            TabView {
                NavigationStack {
                    DashboardView()
                }
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2")
                }

                NavigationStack {
                    AndroidDisplayView()
                }
                .tabItem {
                    Label("Display", systemImage: "iphone")
                }

                NavigationStack {
                    APKImportView()
                }
                .tabItem {
                    Label("APKs", systemImage: "shippingbox")
                }

                NavigationStack {
                    StorageManagerView()
                }
                .tabItem {
                    Label("Storage", systemImage: "internaldrive")
                }

                NavigationStack {
                    SettingsHubView()
                }
                .tabItem {
                    Label("Settings", systemImage: "slider.horizontal.3")
                }
            }
            .tint(DroidBoxTheme.accent)
        }
    }
}

/// Secondary navigation hub exposing Network, VM Settings, Logs, Installed Apps, and About/Licenses.
public struct SettingsHubView: View {
    public var body: some View {
        List {
            Section("Virtual Machine") {
                NavigationLink("VM Status & Diagnostics") { VMStatusView() }
                NavigationLink("VM Configuration") { VMSettingsView() }
                NavigationLink("Network Mode") { NetworkSettingsView() }
                NavigationLink("Installed Android Apps") { InstalledAppsView() }
            }
            Section("Support & Legal") {
                NavigationLink("Troubleshooting & Logs") { LogsView() }
                NavigationLink("About & Open-Source Licenses") { AboutLicensesView() }
            }
        }
        .navigationTitle("Settings")
    }
}
