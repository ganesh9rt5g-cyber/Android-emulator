//
//  VMConfiguration.swift
//  DroidBox-iOS
//

import Foundation

public struct VMConfiguration: Codable, Equatable {
    public var profileId: String
    public var cpuCores: Int
    public var memoryMB: Int
    public var executionBackend: ExecutionBackend
    public var displayWidth: Int
    public var displayHeight: Int
    public var displayDPI: Int
    public var networkMode: NetworkMode
    public var dnsServers: [String]
    public var enableVirtioInput: Bool
    public var enableSerialConsole: Bool
    public var diskImageFilename: String
    public var systemImageFilename: String
    public var adbLoopbackPort: Int

    public static let `default` = VMConfiguration(
        profileId: "aosp-arm64-15-gsi",
        cpuCores: 2,
        memoryMB: 2048,
        executionBackend: .tci,
        displayWidth: 720,
        displayHeight: 1600,
        displayDPI: 320,
        networkMode: .offline,
        dnsServers: ["1.1.1.1", "8.8.8.8"],
        enableVirtioInput: true,
        enableSerialConsole: true,
        diskImageFilename: "android_userdata.qcow2",
        systemImageFilename: "aosp_arm64_system.img",
        adbLoopbackPort: 5555
    )

    /// Generates the real QEMU command line arguments for an ARM64 `virt` machine.
    public func buildQEMUArguments(
        systemImageURL: URL,
        userdataDiskURL: URL,
        firmwareURL: URL?
    ) -> [String] {
        var args: [String] = [
            "qemu-system-aarch64",
            "-machine", "virt,highmem=on",
            "-cpu", "cortex-a72",
            "-smp", "\(max(1, min(cpuCores, 4)))",
            "-m", "\(max(512, memoryMB))",
            "-accel", executionBackend == .tcgJIT ? "tcg,thread=multi" : "tcg,thread=single,tb-size=64"
        ]

        if let firmwareURL {
            args += ["-bios", firmwareURL.path]
        }

        // System image (read-only base) + persistent userdata disk (read-write)
        args += [
            "-drive", "if=none,id=sys0,file=\(systemImageURL.path),format=raw,readonly=on",
            "-device", "virtio-blk-pci,drive=sys0",
            "-drive", "if=none,id=data0,file=\(userdataDiskURL.path),format=qcow2",
            "-device", "virtio-blk-pci,drive=data0"
        ]

        // Display & input
        args += [
            "-device", "virtio-gpu-pci,xres=\(displayWidth),yres=\(displayHeight)",
            "-display", "none" // Framebuffer consumed via DisplayChangeListener bridge
        ]

        if enableVirtioInput {
            args += [
                "-device", "virtio-keyboard-pci",
                "-device", "virtio-tablet-pci"
            ]
        }

        // Serial console for early boot diagnostics
        if enableSerialConsole {
            args += ["-serial", "stdio"]
        }

        // Networking: explicit offline isolation vs libslirp user-mode NAT
        switch networkMode {
        case .offline:
            args += ["-nic", "none"]
        case .onlineSlirp:
            args += [
                "-netdev", "user,id=net0,hostfwd=tcp:127.0.0.1:\(adbLoopbackPort)-:5555",
                "-device", "virtio-net-pci,netdev=net0"
            ]
        }

        // Guest control socket (QMP loopback)
        args += [
            "-qmp", "tcp:127.0.0.1:4444,server,nowait",
            "-no-reboot"
        ]

        return args
    }
}
