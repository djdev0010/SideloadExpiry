import Foundation
import SideloadCore

/// Read-only queries through Xcode's `devicectl`.
enum DeviceControl {
    struct Failure: LocalizedError {
        let errorDescription: String?
    }

    static func devices() async throws -> [Device] {
        try DeviceControlParser.devices(from: await json(["list", "devices"]))
    }

    static func scan(device: String) async throws -> [AppExpiry] {
        let apps = try await json(["device", "info", "apps", "--device", device])
        let profiles = try await json(
            ["device", "profile", "list", "--device", device, "--type", "provisioning"])
        return ExpiryMatcher.match(
            apps: try DeviceControlParser.apps(from: apps),
            profiles: try DeviceControlParser.profiles(from: profiles))
    }

    /// PNG data for an app's icon, cached on disk so it is fetched from the device only once.
    static func icon(device: String, bundleID: String) async -> Data? {
        let folder = URL.cachesDirectory.appending(path: "SideloadExpiry/icons")
        let file = folder.appending(path: "\(bundleID).png")
        if let data = try? Data(contentsOf: file) { return data }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        _ = try? await run([
            "device", "info", "appIcon", "--device", device, "--app-bundle-id", bundleID,
            "--width", "60", "--height", "60", "--scale", "2", "--destination", file.path,
        ])
        return try? Data(contentsOf: file)
    }

    private static func json(_ arguments: [String]) async throws -> Data {
        let output = URL.temporaryDirectory.appending(path: "devicectl-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: output) }
        try await run(arguments + ["--json-output", output.path])
        return try Data(contentsOf: output)
    }

    private static func run(_ arguments: [String]) async throws {
        try await Task.detached {
            let process = Process()
            let errors = Pipe()
            process.executableURL = URL(filePath: "/usr/bin/xcrun")
            process.arguments = ["devicectl"] + arguments + ["--quiet", "--timeout", "60"]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = errors
            try process.run()
            let message = errors.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else {
                let text = String(decoding: message, as: UTF8.self)
                throw Failure(errorDescription: text.isEmpty ? "devicectl failed." : text)
            }
        }.value
    }
}
