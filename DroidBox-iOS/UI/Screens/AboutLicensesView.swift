//
//  AboutLicensesView.swift
//  DroidBox-iOS
//

import SwiftUI

public struct AboutLicensesView: View {
    public var body: some View {
        List {
            Section("Application") {
                LabeledContent("Product", value: "DroidBox iOS")
                LabeledContent("Version", value: "1.0.0 (Build 1)")
                LabeledContent("License", value: "GPL-2.0-only (when linked with QEMU)")
            }

            Section("Open-Source Dependencies") {
                LicenseRow(name: "QEMU 11.2.0 / utmapp/qemu", license: "GPL-2.0", note: "ARM64 system emulation engine")
                LicenseRow(name: "libslirp 4.9.9", license: "BSD-3-Clause", note: "User-space NAT networking")
                LicenseRow(name: "Pixman 0.46.4", license: "MIT", note: "Pixel manipulation backend")
                LicenseRow(name: "GLib 2.86.5", license: "LGPL-2.1-or-later", note: "Core runtime dependency of QEMU")
                LicenseRow(name: "AOSP Android GSI", license: "Apache-2.0 / GPL-2.0", note: "User-supplied guest OS (no GMS bundled)")
            }

            Section("Trademark & Compliance Notice") {
                Text("Android is a trademark of Google LLC. iPhone and Xcode are trademarks of Apple Inc. DroidBox iOS does not redistribute Google Play Store, Google Play Services, or proprietary firmware.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("About & Licenses")
    }
}

private struct LicenseRow: View {
    let name: String
    let license: String
    let note: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(name).font(.subheadline.weight(.semibold))
                Spacer()
                Text(license).font(.caption.monospaced()).foregroundStyle(.secondary)
            }
            Text(note).font(.caption).foregroundStyle(.secondary)
        }
    }
}
