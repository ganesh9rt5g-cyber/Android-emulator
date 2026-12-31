//
//  InstalledPackage.swift
//  DroidBox-iOS
//

import Foundation

public struct InstalledPackage: Identifiable, Equatable, Codable {
    public let id: String
    public let packageName: String
    public let displayName: String
    public let versionName: String
    public let versionCode: Int
    public let apkSizeBytes: Int64
    public let installedAt: Date
    public let abi: String
}

public enum APKInstallStatus: Equatable {
    case idle
    case validating
    case staged(metadata: APKMetadata)
    case transferring(progress: Double)
    case awaitingAndroidPM
    case installed(packageName: String)
    case failed(message: String)
}

public struct APKMetadata: Identifiable, Equatable, Codable {
    public let id: UUID
    public let fileName: String
    public let localPath: String
    public let fileSizeBytes: Int64
    public let sha256: String
    public let hasValidZIPHeader: Bool
    public let containsAndroidManifest: Bool
    public let containsClassesDex: Bool
    public let detectedABIs: [String]
    public let importedAt: Date

    public var isArm64Compatible: Bool {
        detectedABIs.isEmpty || detectedABIs.contains("arm64-v8a")
    }
}
