//
//  AndroidGuestProfile.swift
//  DroidBox-iOS
//

import Foundation

public struct AndroidGuestProfile: Identifiable, Equatable, Codable {
    public let id: String
    public let name: String
    public let androidVersion: String
    public let apiLevel: Int
    public let abi: String
    public let includesGMS: Bool
    public let sourceURL: String
    public let licenseSummary: String
    public let minimumRAMMB: Int
    public let recommendedDiskGB: Int
    public let notes: String

    public static let supportedProfiles: [AndroidGuestProfile] = [
        AndroidGuestProfile(
            id: "aosp-arm64-15-gsi",
            name: "AOSP Android 15 ARM64 GSI",
            androidVersion: "15",
            apiLevel: 35,
            abi: "arm64-v8a",
            includesGMS: false,
            sourceURL: "https://developer.android.com/about/versions/15/gsi-release-notes",
            licenseSummary: "Apache 2.0 (userspace) / GPLv2 (Linux kernel) — No Google Play / GMS bundled.",
            minimumRAMMB: 2048,
            recommendedDiskGB: 8,
            notes: "Obtain legally from Android Developers GSI releases or build from AOSP source. Do NOT redistribute Google Play Services or proprietary firmware."
        ),
        AndroidGuestProfile(
            id: "aosp-arm64-16-gsi",
            name: "AOSP Android 16 ARM64 GSI",
            androidVersion: "16",
            apiLevel: 36,
            abi: "arm64-v8a",
            includesGMS: false,
            sourceURL: "https://developer.android.com/about/versions/16/gsi-release-notes",
            licenseSummary: "Apache 2.0 (userspace) / GPLv2 (Linux kernel) — No Google Play / GMS bundled.",
            minimumRAMMB: 2560,
            recommendedDiskGB: 10,
            notes: "Requires higher memory headroom via com.apple.developer.kernel.increased-memory-limit entitlement on iPhone 17 Pro."
        )
    ]
}
