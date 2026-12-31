//
//  DroidBoxViewModel.swift
//  DroidBox-iOS
//

import Combine
import CoreGraphics
import Foundation
import SwiftUI

@MainActor
public final class DroidBoxViewModel: ObservableObject {
    @Published public var vmState: VMState = .stopped
    @Published public var configuration: VMConfiguration
    @Published public var storageSnapshot: StorageSnapshot?
    @Published public var jitStatus: JITStatus
    @Published public var stagedAPKs: [APKMetadata] = []
    @Published public var installedPackages: [InstalledPackage] = []
    @Published public var apkInstallStatus: APKInstallStatus = .idle
    @Published public var installedAppsError: String?
    @Published public var lastErrorMessage: String?
    @Published public var hasCompletedOnboarding: Bool

    public let engine: VirtualizationEngineProtocol
    public let storageManager: StorageManager
    public let apkImportService: APKImportService
    public let controlChannel: GuestControlChannel
    public let inputController: GuestInputController
    public let jitAuthorizer: JITAuthorizer
    public let displaySurface: GuestDisplaySurface
    public let networkManager: NetworkManager
    public let logger: DiagnosticLogger

    private let configDefaultsKey = "com.droidbox.ios.vmConfiguration"
    private let onboardingDefaultsKey = "com.droidbox.ios.hasCompletedOnboarding"

    public init(
        engine: VirtualizationEngineProtocol,
        storageManager: StorageManager,
        apkImportService: APKImportService,
        controlChannel: GuestControlChannel,
        inputController: GuestInputController,
        jitAuthorizer: JITAuthorizer,
        displaySurface: GuestDisplaySurface,
        networkManager: NetworkManager,
        logger: DiagnosticLogger
    ) {
        self.engine = engine
        self.storageManager = storageManager
        self.apkImportService = apkImportService
        self.controlChannel = controlChannel
        self.inputController = inputController
        self.jitAuthorizer = jitAuthorizer
        self.displaySurface = displaySurface
        self.networkManager = networkManager
        self.logger = logger

        if let data = UserDefaults.standard.data(forKey: configDefaultsKey),
           let decoded = try? JSONDecoder().decode(VMConfiguration.self, from: data) {
            self.configuration = decoded
        } else {
            self.configuration = .default
        }

        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: onboardingDefaultsKey)
        self.jitStatus = jitAuthorizer.inspectStatus()
        refreshAllState()
    }

    public var activeProfile: AndroidGuestProfile {
        AndroidGuestProfile.supportedProfiles.first { $0.id == configuration.profileId }
            ?? AndroidGuestProfile.supportedProfiles[0]
    }

    public func completeOnboarding() {
        hasCompletedOnboarding = true
        UserDefaults.standard.set(true, forKey: onboardingDefaultsKey)
    }

    public func saveConfiguration() {
        if let encoded = try? JSONEncoder().encode(configuration) {
            UserDefaults.standard.set(encoded, forKey: configDefaultsKey)
        }
        logger.log(.info, category: "Config", message: "Saved VM config: \(configuration.cpuCores) cores, \(configuration.memoryMB) MB, backend=\(configuration.executionBackend.rawValue), net=\(configuration.networkMode.rawValue)")
    }

    public func refreshAllState() {
        storageSnapshot = storageManager.snapshot(for: configuration)
        jitStatus = jitAuthorizer.inspectStatus()
        stagedAPKs = apkImportService.listStagedAPKs()
    }

    public func startAndroidVM() {
        lastErrorMessage = nil
        vmState = .validatingPrerequisites
        refreshAllState()

        guard engine.isEngineLinked else {
            let err = DroidBoxError.qemuEngineNotLinked
            vmState = .failed(reason: err.localizedDescription)
            lastErrorMessage = err.localizedDescription
            logger.log(.error, category: "VM", message: err.localizedDescription)
            return
        }

        guard storageManager.hasMinimumSpaceForBoot() else {
            let err = DroidBoxError.insufficientStorage(requiredGB: 2, availableGB: Int((storageSnapshot?.freeDeviceBytes ?? 0) / 1_073_741_824))
            vmState = .failed(reason: err.localizedDescription)
            lastErrorMessage = err.localizedDescription
            return
        }

        if configuration.executionBackend == .tcgJIT && !jitStatus.isDebuggerAttached {
            vmState = .awaitingJITAuthorization
            lastErrorMessage = "TCG JIT requires debugger authorization on iOS 26+. Attach StikDebug/Xcode or switch to TCI interpreter mode."
            logger.log(.warning, category: "JIT", message: lastErrorMessage ?? "")
            return
        }

        let sysURL = storageManager.systemImageURL(for: configuration)
        let dataURL = storageManager.userdataDiskURL(for: configuration)
        let fwURL = storageManager.firmwareURL()

        do {
            vmState = .booting
            try engine.start(
                configuration: configuration,
                systemImageURL: sysURL,
                userdataDiskURL: dataURL,
                firmwareURL: fwURL
            )
            // Note: In a linked build, `vmState = .running` should only be set once
            // QMP/serial reports guest boot completion.
            logger.log(.info, category: "VM", message: "QEMU launch invoked; waiting for guest framebuffer/QMP ready signal.")
        } catch {
            vmState = .failed(reason: error.localizedDescription)
            lastErrorMessage = error.localizedDescription
            logger.log(.error, category: "VM", message: error.localizedDescription)
        }
    }

    public func requestShutdown() {
        do {
            vmState = .shuttingDown
            try engine.requestGracefulShutdown()
            logger.log(.info, category: "VM", message: "ACPI/QMP graceful shutdown requested.")
        } catch {
            lastErrorMessage = error.localizedDescription
            vmState = .stopped
            logger.log(.warning, category: "VM", message: "Shutdown request failed: \(error.localizedDescription)")
        }
    }

    public func forceStopVM() {
        do {
            try engine.forceStop()
        } catch {
            logger.log(.warning, category: "VM", message: "Force stop returned: \(error.localizedDescription)")
        }
        displaySurface.clear()
        networkManager.resetGuestVerification()
        vmState = .stopped
    }

    public func handleImportedAPK(url: URL) {
        apkInstallStatus = .validating
        do {
            let metadata = try apkImportService.importAPK(from: url)
            stagedAPKs = apkImportService.listStagedAPKs()
            apkInstallStatus = .staged(metadata: metadata)
            refreshAllState()
        } catch {
            apkInstallStatus = .failed(message: error.localizedDescription)
            logger.log(.error, category: "APKImport", message: error.localizedDescription)
        }
    }

    public func installStagedAPK(_ metadata: APKMetadata) {
        Task {
            apkInstallStatus = .transferring(progress: 0.1)
            do {
                let confirmedPkg = try await apkImportService.requestGuestInstallation(
                    metadata: metadata,
                    adbPort: configuration.adbLoopbackPort
                ) { [weak self] progress in
                    Task { @MainActor in
                        self?.apkInstallStatus = .transferring(progress: progress)
                    }
                }
                apkInstallStatus = .installed(packageName: confirmedPkg)
                await refreshInstalledPackages()
            } catch {
                apkInstallStatus = .failed(message: error.localizedDescription)
                logger.log(.warning, category: "APKInstall", message: error.localizedDescription)
            }
        }
    }

    public func removeStagedAPK(_ metadata: APKMetadata) {
        do {
            try apkImportService.deleteStagedAPK(metadata)
            refreshAllState()
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    public func refreshInstalledPackages() async {
        installedAppsError = nil
        do {
            installedPackages = try await controlChannel.fetchInstalledPackages(adbPort: configuration.adbLoopbackPort)
        } catch {
            installedPackages = []
            installedAppsError = error.localizedDescription
        }
    }

    public func deleteUserdataDisk() {
        do {
            try storageManager.deleteUserdataDisk(for: configuration, isVMRunning: vmState.isActive)
            refreshAllState()
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    public func sendTouch(normalizedPoint: CGPoint, isDown: Bool) {
        guard vmState == .running else { return }
        inputController.sendTouch(normalizedPoint: normalizedPoint, isDown: isDown)
    }

    public func sendNavigationKey(_ key: AndroidNavigationKey) {
        guard vmState == .running else { return }
        inputController.sendNavigationKey(key)
    }
}
