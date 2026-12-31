//
//  APKMetadataParser.swift
//  DroidBox-iOS
//
//  Validates real APK archive structure (ZIP magic bytes + entry scan for
//  AndroidManifest.xml, classes.dex, and native lib/<abi>/ folders) and computes
//  SHA-256 digest using CryptoKit. Zero external dependencies.
//

import CryptoKit
import Foundation

public final class APKMetadataParser {
    public init() {}

    public func inspectAPK(at fileURL: URL) throws -> APKMetadata {
        let attributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
        let fileSize = (attributes[.size] as? Int64) ?? 0
        guard fileSize > 22 else {
            throw DroidBoxError.invalidAPKArchive(reason: "File is too small (\(fileSize) bytes) to be a valid APK/ZIP archive.")
        }

        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }

        let header = try handle.read(upToCount: 4) ?? Data()
        let isZIP = header.count == 4 && header[0] == 0x50 && header[1] == 0x4B && header[2] == 0x03 && header[3] == 0x04
        guard isZIP else {
            throw DroidBoxError.invalidAPKArchive(reason: "Missing ZIP local file header signature (PK\\x03\\x04).")
        }

        // Compute SHA-256 in streaming 1 MB chunks to avoid spiking iOS memory limits.
        try handle.seek(toOffset: 0)
        var hasher = SHA256()
        while let chunk = try handle.read(upToCount: 1_048_576), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        let digest = hasher.finalize().map { String(format: "%02x", $0) }.joined()

        // Scan central directory filenames without extracting the entire APK.
        let entries = try scanZIPCentralDirectoryNames(handle: handle, fileSize: UInt64(fileSize))
        let hasManifest = entries.contains("AndroidManifest.xml")
        let hasDex = entries.contains { $0.hasPrefix("classes") && $0.hasSuffix(".dex") }

        var abis = Set<String>()
        for entry in entries where entry.hasPrefix("lib/") {
            let parts = entry.split(separator: "/")
            if parts.count >= 2 {
                abis.insert(String(parts[1]))
            }
        }

        return APKMetadata(
            id: UUID(),
            fileName: fileURL.lastPathComponent,
            localPath: fileURL.path,
            fileSizeBytes: fileSize,
            sha256: digest,
            hasValidZIPHeader: true,
            containsAndroidManifest: hasManifest,
            containsClassesDex: hasDex,
            detectedABIs: abis.sorted(),
            importedAt: Date()
        )
    }

    private func scanZIPCentralDirectoryNames(handle: FileHandle, fileSize: UInt64) throws -> [String] {
        let maxSearch = min(fileSize, 65_557)
        let startOffset = fileSize - maxSearch
        try handle.seek(toOffset: startOffset)
        guard let tail = try handle.readToEnd() else { return [] }

        // Find End of Central Directory signature: 0x06054b50 (little-endian: 50 4B 05 06)
        var eocdIndex: Int?
        if tail.count >= 22 {
            for idx in stride(from: tail.count - 22, through: 0, by: -1) {
                if tail[idx] == 0x50 && tail[idx + 1] == 0x4B && tail[idx + 2] == 0x05 && tail[idx + 3] == 0x06 {
                    eocdIndex = idx
                    break
                }
            }
        }
        guard let eocd = eocdIndex, eocd + 22 <= tail.count else { return [] }

        let cdSize = readUInt32LE(tail, offset: eocd + 12)
        let cdOffset = readUInt32LE(tail, offset: eocd + 16)
        guard UInt64(cdOffset) + UInt64(cdSize) <= fileSize else { return [] }

        try handle.seek(toOffset: UInt64(cdOffset))
        guard let cdData = try handle.read(upToCount: Int(cdSize)) else { return [] }

        var names: [String] = []
        var pos = 0
        while pos + 46 <= cdData.count {
            guard cdData[pos] == 0x50 && cdData[pos + 1] == 0x4B && cdData[pos + 2] == 0x01 && cdData[pos + 3] == 0x02 else {
                break
            }
            let nameLen = Int(readUInt16LE(cdData, offset: pos + 28))
            let extraLen = Int(readUInt16LE(cdData, offset: pos + 30))
            let commentLen = Int(readUInt16LE(cdData, offset: pos + 32))
            let nameStart = pos + 46
            let nameEnd = nameStart + nameLen
            guard nameEnd <= cdData.count else { break }

            if let name = String(data: cdData.subdata(in: nameStart..<nameEnd), encoding: .utf8) {
                names.append(name)
            }
            pos = nameEnd + extraLen + commentLen
        }
        return names
    }

    private func readUInt16LE(_ data: Data, offset: Int) -> UInt16 {
        UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }

    private func readUInt32LE(_ data: Data, offset: Int) -> UInt32 {
        UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }
}
