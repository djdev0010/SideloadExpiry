import Foundation
import SideloadCore
import UserNotifications

/// Schedules one macOS notification per app. macOS delivers them even when this app is closed.
enum Reminders {
    static func update(device: Device, apps: [AppExpiry], hidden: Set<String>, leadDays: Int) async {
        // Notifications need a bundled .app; `swift run` has no bundle identifier.
        guard Bundle.main.bundleIdentifier != nil else { return }
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }

        let prefix = "\(device.id)|"
        let pending = await center.pendingNotificationRequests()
            .map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: pending)

        let defaults = UserDefaults.standard
        var sentNow = Set(defaults.stringArray(forKey: "sentReminders") ?? [])
        for item in apps where !hidden.contains(item.id) {
            guard let expires = item.expires, expires > .now,
                  let due = Calendar.current.date(byAdding: .day, value: -leadDays, to: expires)
            else { continue }
            let id = "\(prefix)\(item.id)|\(Int(expires.timeIntervalSince1970))"
            // Already inside the warning window: notify once, right away.
            if due <= .now, !sentNow.insert(id).inserted { continue }

            let content = UNMutableNotificationContent()
            content.title = "\(item.app.name) expires soon"
            content.body = "On \(device.name), \(expires.formatted(date: .abbreviated, time: .shortened)). Refresh or reinstall it."
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: max(due.timeIntervalSinceNow, 1), repeats: false)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
        defaults.set(Array(sentNow), forKey: "sentReminders")
    }
}
