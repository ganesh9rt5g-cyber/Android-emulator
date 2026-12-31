//
//  DroidBoxTheme.swift
//  DroidBox-iOS
//

import SwiftUI

public enum DroidBoxTheme {
    public static let accent = Color(red: 0.145, green: 0.388, blue: 0.922) // #2563EB
    public static let cardCornerRadius: CGFloat = 14
    public static let sectionSpacing: CGFloat = 16

    public static func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useGB, .useMB, .useKB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}

public struct SurfaceCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    public func body(content: Content) -> some View {
        content
            .padding(16)
            .background(colorScheme == .dark ? Color(white: 0.11) : Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: DroidBoxTheme.cardCornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DroidBoxTheme.cardCornerRadius, style: .continuous)
                    .strokeBorder(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.07), lineWidth: 1)
            )
    }
}

public extension View {
    func droidBoxCard() -> some View {
        modifier(SurfaceCardModifier())
    }
}
