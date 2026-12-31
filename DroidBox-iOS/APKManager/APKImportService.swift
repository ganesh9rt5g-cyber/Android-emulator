//
//  APKImportService.swift
//  DroidBox-iOS
//

import Foundation

public final class APKImportService {
    private let parser = APKMetadataParser()
    private let storageManager: StorageManager
    private let controlChannel: GuestControlChannel
    private let logger: DiagnosticLogger

    public init(
        storageManager: StorageManager,
        controlChannel: GuestControlChannel,
        logger: DiagnosticLogger
    ) {
        self.storageManager = storageManager
        self.controlChannel = controlChannel
        self.logger = logger
    }

    /// Copies a security-scoped APK URL from the iOS Files picker into sandbox storage and validates structure.
    public func importAPK(from sourceURL: URL) throws -> APKMetadata {
        let accessed = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        let ext = sourceURL.pathExtension.lowercased()
        guard ext == "apk" else {
            throw DroidBoxError.invalidAPKArchive(reason: "Expected a .apk file, received '.\(ext)'.")
        }

        let stagingDir = try storageManager.ensureAPKStagingDirectory()
        let destinationURL = stagingDir.appendingPathComponent(sourceURL.lastPathComponent)

        if FileManager.default.fileExists(atPath: destinationURL.path) {
            try FileManager.default.removeItem(at: destinationURL)
        }
        try FileManager.default.copyItem(at: sourceURL, to: destinationURL)

        let metadata = try parser.inspectAPK(at: destinationURL)
        guard metadata.containsAndroidManifest else {
            throw DroidBoxError.invalidAPKArchive(reason: "Archive is missing AndroidManifest.xml.")
        }

        logger.log(
            .info,
            category: "APKImport",
            message: "Validated \(metadata.fileName) (\(metadata.fileSizeBytes) bytes, SHA-256: \(metadata.sha256.prefix(12))..., ABIs: \(metadata.detectedABIs.joined(separator: ", ")))"
        )
        return metadata
    }

    public func listStagedAPKs() -> [APKMetadata] {
        guard let dir = try? storageManager.ensureAPKStagingDirectory(),
              let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.fileSizeKey]) else {
            return []
        }
        return files
            .filter { $0.pathExtension.lowercased() == "apk" }
            .compactMap { try? parser.inspectAPK(at: $0) }
            .sorted { $0.importedAt > $1.importedAt }
    }

    public func deleteStagedAPK(_ metadata: APKMetadata) throws {
        let url = URL(fileURLWithPath: metadata.localPath)
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    public func requestGuestInstallation(
        metadata: APKMetadata,
        adbPort: Int,
        onProgress: @escaping (Double) -> Void
    ) async throws -> String {
        onProgress(0.25)
        let localURL = URL(fileURLWithPath: metadata.localPath)
        let result = try await controlChannel.installAPK(localFileURL: localURL, adbPort: adbPort)
        onProgress(1.0)
        return result
    }
}
