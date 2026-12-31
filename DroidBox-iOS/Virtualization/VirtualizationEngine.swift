//
//  VirtualizationEngine.swift
//  DroidBox-iOS
//

import Foundation

public protocol VirtualizationEngineProtocol: AnyObject {
    var isEngineLinked: Bool { get }
    var engineVersion: String { get }
    var isRunning: Bool { get }
    func availableMemoryMB() -> Int
    func start(configuration: VMConfiguration, systemImageURL: URL, userdataDiskURL: URL, firmwareURL: URL?) throws
    func requestGracefulShutdown() throws
    func forceStop() throws
}

/// Real wrapper around the QEMUBridge C ABI.
/// Never simulates a booted Android OS when `libqemu-system-aarch64` is unlinked.
public final class QEMUArm64Engine: VirtualizationEngineProtocol {
    private let logger: DiagnosticLogger
    private let vmQueue = DispatchQueue(label: "com.droidbox.ios.qemu-thread", qos: .userInitiated)

    public init(logger: DiagnosticLogger) {
        self.logger = logger
    }

    public var isEngineLinked: Bool {
        dbx_qemu_is_linked()
    }

    public var engineVersion: String {
        String(cString: dbx_qemu_version_string())
    }

    public var isRunning: Bool {
        dbx_qemu_is_running()
    }

    public func availableMemoryMB() -> Int {
        Int(dbx_available_memory_bytes() / (1024 * 1024))
    }

    public func start(
        configuration: VMConfiguration,
        systemImageURL: URL,
        userdataDiskURL: URL,
        firmwareURL: URL?
    ) throws {
        guard isEngineLinked else {
            throw DroidBoxError.qemuEngineNotLinked
        }

        let availMB = availableMemoryMB()
        if availMB > 0 && configuration.memoryMB > max(256, availMB - 384) {
            throw DroidBoxError.insufficientMemory(requestedMB: configuration.memoryMB, availableMB: availMB)
        }

        guard FileManager.default.fileExists(atPath: systemImageURL.path) else {
            throw DroidBoxError.missingGuestImage(path: systemImageURL.lastPathComponent)
        }

        guard FileManager.default.fileExists(atPath: userdataDiskURL.path) else {
            throw DroidBoxError.missingUserdataDisk(path: userdataDiskURL.lastPathComponent)
        }

        let args = configuration.buildQEMUArguments(
            systemImageURL: systemImageURL,
            userdataDiskURL: userdataDiskURL,
            firmwareURL: firmwareURL
        )

        logger.log(.info, category: "Virtualization", message: "Launching QEMU: \(args.joined(separator: " "))")

        let accel: dbx_accel_mode_t = (configuration.executionBackend == .tcgJIT) ? DBX_ACCEL_TCG_JIT : DBX_ACCEL_TCI

        let status = try startBlockingBridge(args: args, accel: accel)
        if status != DBX_OK {
            throw DroidBoxError.engineStartFailed(code: Int(status.rawValue))
        }
    }

    private func startBlockingBridge(args: [String], accel: dbx_accel_mode_t) throws -> dbx_status_t {
        let cStrings = args.map { strdup($0) }
        defer { cStrings.forEach { free($0) } }

        let constPtrs: [UnsafePointer<CChar>?] = cStrings.map { UnsafePointer($0) }
        var result: dbx_status_t = DBX_ERR_INIT_FAILED
        let semaphore = DispatchSemaphore(value: 0)

        let contextPtr = Unmanaged.passUnretained(logger).toOpaque()
        vmQueue.async {
            constPtrs.withUnsafeBufferPointer { buffer in
                result = dbx_qemu_start(
                    Int32(buffer.count),
                    buffer.baseAddress,
                    accel,
                    { level, messagePtr, rawCtx in
                        guard let messagePtr, let rawCtx else { return }
                        let log = Unmanaged<DiagnosticLogger>.fromOpaque(rawCtx).takeUnretainedValue()
                        let msg = String(cString: messagePtr)
                        let severity: LogSeverity = (level >= 2) ? .error : (level == 1 ? .warning : .info)
                        log.log(severity, category: "QEMU", message: msg)
                    },
                    contextPtr
                )
            }
            semaphore.signal()
        }

        // Wait briefly for immediate init failure; long-running loops continue on vmQueue.
        let waitResult = semaphore.wait(timeout: .now() + .milliseconds(350))
        if waitResult == .timedOut {
            return DBX_OK
        }
        return result
    }

    public func requestGracefulShutdown() throws {
        guard isEngineLinked else { throw DroidBoxError.qemuEngineNotLinked }
        let status = dbx_qemu_request_shutdown()
        if status != DBX_OK {
            throw DroidBoxError.vmNotRunning
        }
    }

    public func forceStop() throws {
        guard isEngineLinked else { throw DroidBoxError.qemuEngineNotLinked }
        let status = dbx_qemu_force_stop()
        if status != DBX_OK {
            throw DroidBoxError.vmNotRunning
        }
    }
}
