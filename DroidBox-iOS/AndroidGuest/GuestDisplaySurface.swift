//
//  GuestDisplaySurface.swift
//  DroidBox-iOS
//
//  Represents the guest framebuffer output state. Renders a real CGImage only
//  when QEMU's DisplayChangeListener provides live guest pixels.
//

import CoreGraphics
import Foundation

public struct GuestDisplayFrame {
    public let width: Int
    public let height: Int
    public let image: CGImage
    public let timestamp: Date
}

public final class GuestDisplaySurface: ObservableObject {
    @Published public private(set) var currentFrame: GuestDisplayFrame?
    @Published public private(set) var isSignalActive: Bool = false

    public init() {}

    public func updateFrame(width: Int, height: Int, image: CGImage) {
        DispatchQueue.main.async {
            self.currentFrame = GuestDisplayFrame(width: width, height: height, image: image, timestamp: Date())
            self.isSignalActive = true
        }
    }

    public func clear() {
        DispatchQueue.main.async {
            self.currentFrame = nil
            self.isSignalActive = false
        }
    }
}
