//
//  StorageManager.swift
//  DroidBox-iOS
//
//  Manages persistent guest disk storage, free-space validation, QCOW2/RAW
//  magic-byte verification, and safe destructive deletion guards.
//

import Foundation

public struct StorageSnapshot: Equatable {
    public let baseDirectoryPath: String
    public let freeDeviceBytes: Int64
    public let systemImagePresent: Bool
    public let systemImageSizeBytes: Int64
    public let userdataDiskPresent: Bool
    public let userdataDiskSizeBytes: Int64
    public let userdataDiskHeaderValid: Bool
    public let stagedAPKCount: Int
    public let stagedAPKTotalBytes: Int64
}

public final class StorageManager {
    private let fileManager = FileManager.default
    private let logger: DiagnosticLogger

    public init(logger: DiagnosticLogger) {
        self.logger = logger
    }

    public var rootDirectory: URL {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("DroidBox", isDirectory: true)
    }

    public var imagesDirectory: URL {
        rootDirectory.appendingPathComponent("Images", isDirectory: true)
    }

    public var apkStagingDirectory: URL {
        rootDirectory.appendingPathComponent("ImportedAPKs", isDirectory: true)
    }

    public func ensureDirectories() throws {
        try fileManager.createDirectory(at: rootDirectory, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: imagesDirectory, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: apkStagingDirectory, withIntermediateDirectories: true)
    }

    public func ensureAPKStagingDirectory() throws -> URL {
        try ensureDirectories()
        return apkStagingDirectory
    }

    public func systemImageURL(for config: VMConfiguration) -> URL {
        imagesDirectory.appendingPathComponent(config.systemImageFilename)
    }

    public func userdataDiskURL(for config: VMConfiguration) -> URL {
        imagesDirectory.appendingPathComponent(config.diskImageFilename)
    }

    public func firmwareURL() -> URL? {
        let candidate = imagesDirectory.appendingPathComponent("QEMU_EFI.fd")
        return fileManager.fileExists(atPath: candidate.path) ? candidate : nil
    }

    public func availableDeviceBytes() -> Int64 {
        do {
            let values = try rootDirectory.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
            return values.volumeAvailableCapacityForImportantUsage ?? 0
        } catch {
            return 0
        }
    }

    public func validateQCOW2Header(at url: URL) -> Bool {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return false }
        defer { try? handle.close() }
        guard let magic = try? handle.read(upToCount: 4), magic.count == 4 else { return false }
        // QCOW2 magic header is "QFI\xfb" (0x51 0x46 0x49 0xFB)
        return magic[0] == 0x51 && magic[1] == 0x46 && magic[2] == 0x49 && magic[3] == 0xFB
    }

    public func snapshot(for config: VMConfiguration) -> StorageSnapshot {
        try? ensureDirectories()
        let sysURL = systemImageURL(for: config)
        let dataURL = userdataDiskURL(for: config)

        let sysSize = fileSize(at: sysURL)
        let dataSize = fileSize(at: dataURL)
        let dataExists = fileManager.fileExists(atPath: dataURL.path)

        let apkFiles = (try? fileManager.contentsOfDirectory(at: apkStagingDirectory, includingPropertiesForKeys: [.fileSizeKey])) ?? []
        let apks = apkFiles.filter { $0.pathExtension.lowercased() == "apk" }
        let apkBytes = apks.reduce(Int64(0)) { $0 + fileSize(at: $1) }

        return StorageSnapshot(
            baseDirectoryPath: rootDirectory.path,
            freeDeviceBytes: availableDeviceBytes(),
            systemImagePresent: fileManager.fileExists(atPath: sysURL.path),
            systemImageSizeBytes: sysSize,
            userdataDiskPresent: dataExists,
            userdataDiskSizeBytes: dataSize,
            userdataDiskHeaderValid: dataExists ? validateQCOW2Header(at: dataURL) : false,
            stagedAPKCount: apks.count,
            stagedAPKTotalBytes: apkBytes
        )
    }

    /// Deletes only the persistent Android userdata disk after explicit user confirmation.
    public func deleteUserdataDisk(for config: VMConfiguration, isVMRunning: Bool) throws {
        guard !isVMRunning else {
            throw DroidBoxError.cannotModifyDiskWhileRunning
        }
        let dataURL = userdataDiskURL(for: config)
        if fileManager.fileExists(atPath: dataURL.path) {
            try fileManager.removeItem(at: dataURL)
            logger.log(.warning, category: "Storage", message: "User deleted persistent Android userdata disk: \(dataURL.lastPathComponent)")
        }
    }

    public func hasMinimumSpaceForBoot(requiredBytes: Int64 = 2_147_483_648) -> Bool {
        let free = availableDeviceBytes()
        return free == 0 ? true : free >= requiredBytes
    }

    private func fileSize(at url: URL) -> Int64 {
        guard let attrs = try? fileManager.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? Int64 else {
            return 0
        }
        return size
    }
}
