//
//  AppEnvironment.swift
//  DroidBox-iOS
//

import Foundation

@MainActor
public final class AppEnvironment: ObservableObject {
    public let logger: DiagnosticLogger
    public let storageManager: StorageManager
    public let controlChannel: GuestControlChannel
    public let inputController: GuestInputController
    public let apkImportService: APKImportService
    public let networkManager: NetworkManager
    public let displaySurface: GuestDisplaySurface
    public let jitAuthorizer: JITAuthorizer
    public let engine: QEMUArm64Engine
    public let viewModel: DroidBoxViewModel

    public init() {
        let logger = DiagnosticLogger()
        let storageManager = StorageManager(logger: logger)
        let controlChannel = GuestControlChannel(logger: logger)
        let inputController = GuestInputController(controlChannel: controlChannel, logger: logger)
        let apkImportService = APKImportService(storageManager: storageManager, controlChannel: controlChannel, logger: logger)
        let networkManager = NetworkManager()
        let displaySurface = GuestDisplaySurface()
        let jitAuthorizer = JITAuthorizer()
        let engine = QEMUArm64Engine(logger: logger)

        self.logger = logger
        self.storageManager = storageManager
        self.controlChannel = controlChannel
        self.inputController = inputController
        self.apkImportService = apkImportService
        self.networkManager = networkManager
        self.displaySurface = displaySurface
        self.jitAuthorizer = jitAuthorizer
        self.engine = engine
        self.viewModel = DroidBoxViewModel(
            engine: engine,
            storageManager: storageManager,
            apkImportService: apkImportService,
            controlChannel: controlChannel,
            inputController: inputController,
            jitAuthorizer: jitAuthorizer,
            displaySurface: displaySurface,
            networkManager: networkManager,
            logger: logger
        )
    }
}
