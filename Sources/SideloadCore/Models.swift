import Foundation

public struct Device: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let model: String
    public let lastConnected: Double

    public init(id: String, name: String, model: String, lastConnected: Double) {
        self.id = id
        self.name = name
        self.model = model
        self.lastConnected = lastConnected
    }
}

public struct InstalledApp: Hashable, Sendable {
    public let bundleID: String
    public let name: String
    public let version: String

    public init(bundleID: String, name: String, version: String) {
        self.bundleID = bundleID
        self.name = name
        self.version = version
    }
}

public struct Profile: Hashable, Sendable {
    public let name: String
    public let expires: Date

    public init(name: String, expires: Date) {
        self.name = name
        self.expires = expires
    }
}

public struct AppExpiry: Identifiable, Hashable, Sendable {
    public let app: InstalledApp
    /// `nil` when no provisioning profile on the device can be tied to the app.
    public let expires: Date?

    public var id: String { app.bundleID }
}
