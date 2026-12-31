//
//  GuestInputController.swift
//  DroidBox-iOS
//
//  Translates iOS touch, virtual keyboard, and navigation bar actions into
//  QEMU QMP JSON events targeting virtio-tablet-pci and virtio-keyboard-pci.
//

import CoreGraphics
import Foundation

public enum AndroidNavigationKey: String, CaseIterable {
    case back = "ac_back"
    case home = "ac_home"
    case recents = "menu_pick"
    case power = "power"
    case volumeUp = "volumeup"
    case volumeDown = "volumedown"
}

public final class GuestInputController {
    private let controlChannel: GuestControlChannel
    private let logger: DiagnosticLogger

    public init(controlChannel: GuestControlChannel, logger: DiagnosticLogger) {
        self.controlChannel = controlChannel
        self.logger = logger
    }

    public func sendTouch(normalizedPoint: CGPoint, isDown: Bool) {
        let clampedX = max(0, min(1, normalizedPoint.x))
        let clampedY = max(0, min(1, normalizedPoint.y))
        let absX = Int(clampedX * 32767)
        let absY = Int(clampedY * 32767)

        let payload: [String: Any] = [
            "execute": "input-send-event",
            "arguments": [
                "events": [
                    ["type": "abs", "data": ["axis": "x", "value": absX]],
                    ["type": "abs", "data": ["axis": "y", "value": absY]],
                    ["type": "btn", "data": ["down": isDown, "button": "left"]]
                ]
            ]
        ]

        Task {
            do {
                try await controlChannel.sendQMPCommand(payload)
            } catch {
                logger.log(.warning, category: "Input", message: "Touch event not delivered: \(error.localizedDescription)")
            }
        }
    }

    public func sendNavigationKey(_ key: AndroidNavigationKey) {
        let payload: [String: Any] = [
            "execute": "send-key",
            "arguments": [
                "keys": [["type": "qcode", "data": key.rawValue]]
            ]
        ]
        Task {
            do {
                try await controlChannel.sendQMPCommand(payload)
            } catch {
                logger.log(.warning, category: "Input", message: "Key '\(key.rawValue)' not delivered: \(error.localizedDescription)")
            }
        }
    }

    public func sendText(_ text: String) {
        guard !text.isEmpty else { return }
        for char in text {
            let qcode = mapCharacterToQCode(char)
            let payload: [String: Any] = [
                "execute": "send-key",
                "arguments": [
                    "keys": [["type": "qcode", "data": qcode]]
                ]
            ]
            Task {
                try? await controlChannel.sendQMPCommand(payload)
            }
        }
    }

    private func mapCharacterToQCode(_ char: Character) -> String {
        switch char {
        case " ": return "spc"
        case "\n": return "ret"
        case "\u{8}": return "backspace"
        case ".": return "dot"
        case "-": return "minus"
        case "/": return "slash"
        default: return String(char).lowercased()
        }
    }
}
