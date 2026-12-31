//
//  DroidBoxApp.swift
//  DroidBox-iOS
//

import SwiftUI

@main
struct DroidBoxApp: App {
    @StateObject private var environment = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(environment.viewModel)
                .environmentObject(environment.logger)
                .environmentObject(environment.networkManager)
                .environmentObject(environment.displaySurface)
        }
    }
}
