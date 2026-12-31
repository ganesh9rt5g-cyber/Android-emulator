//
//  AndroidDisplayView.swift
//  DroidBox-iOS
//

import SwiftUI

public struct AndroidDisplayView: View {
    @EnvironmentObject private var viewModel: DroidBoxViewModel
    @EnvironmentObject private var displaySurface: GuestDisplaySurface
    @State private var keyboardText = ""
    @State private var showKeyboardBar = false

    public var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geo in
                ZStack {
                    Color.black

                    if let frame = displaySurface.currentFrame, viewModel.vmState == .running {
                        Image(decorative: frame.image, scale: 1.0)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        let nx = value.location.x / max(geo.size.width, 1)
                                        let ny = value.location.y / max(geo.size.height, 1)
                                        viewModel.sendTouch(normalizedPoint: CGPoint(x: nx, y: ny), isDown: true)
                                    }
                                    .onEnded { value in
                                        let nx = value.location.x / max(geo.size.width, 1)
                                        let ny = value.location.y / max(geo.size.height, 1)
                                        viewModel.sendTouch(normalizedPoint: CGPoint(x: nx, y: ny), isDown: false)
                                    }
                            )
                    } else {
                        VStack(spacing: 12) {
                            Image(systemName: "display")
                                .font(.system(size: 42))
                                .foregroundStyle(.white.opacity(0.5))
                            Text("No Active Guest Framebuffer")
                                .font(.headline)
                                .foregroundStyle(.white)
                            Text("Current state: \(viewModel.vmState.description). DroidBox does not render a simulated Android desktop when QEMU is not booted.")
                                .font(.footnote)
                                .foregroundStyle(.white.opacity(0.65))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 28)
                        }
                    }
                }
            }

            if showKeyboardBar {
                HStack(spacing: 8) {
                    TextField("Send text to Android guest", text: $keyboardText)
                        .textFieldStyle(.roundedBorder)
                    Button("Send") {
                        viewModel.inputController.sendText(keyboardText)
                        keyboardText = ""
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.vmState != .running || keyboardText.isEmpty)
                }
                .padding(10)
                .background(Color(.secondarySystemBackground))
            }

            HStack {
                NavButton(icon: "chevron.backward", label: "Back") {
                    viewModel.sendNavigationKey(.back)
                }
                Spacer()
                NavButton(icon: "circle", label: "Home") {
                    viewModel.sendNavigationKey(.home)
                }
                Spacer()
                NavButton(icon: "square", label: "Recents") {
                    viewModel.sendNavigationKey(.recents)
                }
                Spacer()
                NavButton(icon: "keyboard", label: "Keys") {
                    showKeyboardBar.toggle()
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 12)
            .background(Color(.systemBackground))
        }
        .navigationTitle("Android Display")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct NavButton: View {
    let icon: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.title3)
                Text(label).font(.caption2)
            }
        }
        .foregroundStyle(.primary)
    }
}
