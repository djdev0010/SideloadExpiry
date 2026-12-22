import AppKit
import Observation
import SideloadCore

@MainActor @Observable
final class AppModel {
    private(set) var devices: [Device] = []
    private(set) var apps: [AppExpiry] = []
    private(set) var icons: [String: NSImage] = [:]
    private(set) var isLoading = false
    private(set) var error: String?
    /// The device the last finished scan was for, successful or not.
    private(set) var scannedDevice: String?

    var selectedDevice = UserDefaults.standard.string(forKey: "device") ?? "" {
        didSet {
            guard selectedDevice != oldValue else { return }
            UserDefaults.standard.set(selectedDevice, forKey: "device")
            apps = []
            error = nil
        }
    }

    var hidden = Set(UserDefaults.standard.stringArray(forKey: "hidden") ?? []) {
        didSet { UserDefaults.standard.set(Array(hidden), forKey: "hidden") }
    }

    var leadDays = UserDefaults.standard.object(forKey: "leadDays") as? Int ?? 3 {
        didSet { UserDefaults.standard.set(leadDays, forKey: "leadDays") }
    }

    func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        error = nil
        var scanning = selectedDevice
        // Stays behind if the selection changed mid-scan, so the view scans the new device next.
        defer { scannedDevice = scanning }
        do {
            devices = try await DeviceControl.devices()
            if !devices.contains(where: { $0.id == selectedDevice }) {
                selectedDevice = (devices.first { $0.model.hasPrefix("iPhone") } ?? devices.first)?.id ?? ""
            }
            scanning = selectedDevice
            guard !scanning.isEmpty else {
                error = "No paired iPhone or iPad found. Connect it by cable once and tap Trust."
                return
            }
            let found = try await DeviceControl.scan(device: scanning)
            guard scanning == selectedDevice else { return }
            apps = found
            // Not awaited: the first run waits on the notification permission prompt.
            Task { await updateReminders() }
            for item in found where icons[item.id] == nil {
                if let data = await DeviceControl.icon(device: scanning, bundleID: item.id) {
                    icons[item.id] = NSImage(data: data)
                }
            }
        } catch {
            guard scanning == selectedDevice else { return }
            apps = []
            self.error = "Couldn't read the device. Unlock it and keep it on the same Wi-Fi, or plug it in.\n\n\(error.localizedDescription)"
        }
    }

    func updateReminders() async {
        guard let device = devices.first(where: { $0.id == selectedDevice }), !apps.isEmpty else { return }
        await Reminders.update(device: device, apps: apps, hidden: hidden, leadDays: leadDays)
    }
}
