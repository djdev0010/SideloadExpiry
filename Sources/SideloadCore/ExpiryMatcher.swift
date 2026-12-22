import Foundation

public enum ExpiryMatcher {
    /// Ties each app to its latest-expiring profile, soonest expiry first, unknowns last.
    ///
    /// devicectl does not report a profile's bundle identifier, but the profiles that Xcode and
    /// sideloading tools create are named "... Provisioning Profile: <bundle id>".
    public static func match(apps: [InstalledApp], profiles: [Profile]) -> [AppExpiry] {
        apps.map { app in
            let exact = profiles.filter { target(of: $0) == app.bundleID }
            let usable = exact.isEmpty
                ? profiles.filter { covers(wildcard: target(of: $0), app.bundleID) }
                : exact
            return AppExpiry(app: app, expires: usable.map(\.expires).max())
        }
        .sorted {
            let (a, b) = ($0.expires ?? .distantFuture, $1.expires ?? .distantFuture)
            return a != b ? a < b : $0.app.name.localizedCompare($1.app.name) == .orderedAscending
        }
    }

    /// Whole calendar days from `now` to `date`; 0 means later today.
    public static func daysLeft(until date: Date, from now: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)).day ?? 0
    }

    private static func target(of profile: Profile) -> String {
        guard let range = profile.name.range(of: "Provisioning Profile: ") else { return profile.name }
        return String(profile.name[range.upperBound...])
    }

    private static func covers(wildcard: String, _ bundleID: String) -> Bool {
        wildcard.hasSuffix("*") && bundleID.hasPrefix(wildcard.dropLast())
    }
}
