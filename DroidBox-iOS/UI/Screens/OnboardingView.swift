//
//  OnboardingView.swift
//  DroidBox-iOS
//

import SwiftUI

public struct OnboardingView: View {
    @EnvironmentObject private var viewModel: DroidBoxViewModel

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: "cpu")
                        .font(.system(size: 40, weight: .semibold))
                        .foregroundStyle(DroidBoxTheme.accent)

                    Text("DroidBox iOS")
                        .font(.largeTitle.bold())

                    Text("Local ARM64 Android virtualization powered by QEMU on iPhone.")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 24)

                VStack(alignment: .leading, spacing: 14) {
                    OnboardingRow(
                        icon: "memorychip",
                        title: "QEMU Engine Architecture",
                        detail: "Runs AOSP ARM64 guest images locally using libqemu-system-aarch64. Zero cloud streaming or remote desktop."
                    )
                    OnboardingRow(
                        icon: "exclamationmark.shield",
                        title: "Honest iOS Platform Constraints",
                        detail: "iOS provides no Hypervisor.framework. On iOS 26+ TXM devices (iPhone 17 Pro), TCG JIT requires debugger authorization via StikDebug/Xcode; TCI mode runs without JIT at reduced speed."
                    )
                    OnboardingRow(
                        icon: "shippingbox",
                        title: "Bring Your Own AOSP Image & APKs",
                        detail: "Import legal AOSP ARM64 images and compatible APK packages from the Files app. Google Play Services are not bundled."
                    )
                }
                .droidBoxCard()

                Button {
                    viewModel.completeOnboarding()
                } label: {
                    Text("Open Dashboard")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(DroidBoxTheme.accent)
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
    }
}

private struct OnboardingRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(DroidBoxTheme.accent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}
