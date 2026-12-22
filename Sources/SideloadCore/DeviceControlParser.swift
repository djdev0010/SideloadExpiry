import Foundation

/// Decodes the JSON written by `xcrun devicectl ... -j`.
public enum DeviceControlParser {
    /// Physical, paired iPhones and iPads, most recently connected first.
    public static func devices(from data: Data) throws -> [Device] {
        try decode(DeviceList.self, data).devices.compactMap { entry -> Device? in
            let p = entry.properties
            guard p.hardware.reality == "physical",
                  ["iPhone", "iPad"].contains(p.hardware.deviceType ?? ""),
                  p.connection?.pairingState == "paired"
            else { return nil }
            return Device(
                id: p.hardware.udid ?? entry.identifier,
                name: p.state?.name ?? "Unnamed device",
                model: p.hardware.marketingName ?? "",
                lastConnected: p.connection?.lastConnectionDate ?? 0)
        }
        .sorted { $0.lastConnected > $1.lastConnected }
    }

    public static func apps(from data: Data) throws -> [InstalledApp] {
        try decode(AppList.self, data).apps.map {
            InstalledApp(bundleID: $0.bundleIdentifier, name: $0.name, version: $0.version ?? "")
        }
    }

    public static func profiles(from data: Data) throws -> [Profile] {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return try decode(ProfileList.self, data).provisioningProfiles.compactMap { entry in
            formatter.date(from: entry.expirationDate).map { Profile(name: entry.name, expires: $0) }
        }
    }

    private static func decode<T: Decodable>(_ type: T.Type, _ data: Data) throws -> T {
        try JSONDecoder().decode(Envelope<T>.self, from: data).result
    }

    private struct Envelope<T: Decodable>: Decodable { let result: T }
    private struct DeviceList: Decodable { let devices: [DeviceEntry] }
    private struct DeviceEntry: Decodable {
        let identifier: String
        let properties: Properties
    }
    private struct Properties: Decodable {
        let hardware: Hardware
        let connection: Connection?
        let state: State?
    }
    private struct Hardware: Decodable {
        let udid, reality, deviceType, marketingName: String?
    }
    private struct Connection: Decodable {
        let pairingState: String?
        let lastConnectionDate: Double?
    }
    private struct State: Decodable { let name: String? }
    private struct AppList: Decodable { let apps: [AppEntry] }
    private struct AppEntry: Decodable {
        let bundleIdentifier, name: String
        let version: String?
    }
    private struct ProfileList: Decodable { let provisioningProfiles: [ProfileEntry] }
    private struct ProfileEntry: Decodable { let name, expirationDate: String }
}
