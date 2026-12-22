import SideloadCore
import SwiftUI

struct AppRow: View {
    let item: AppExpiry
    let icon: NSImage?

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let icon {
                    Image(nsImage: icon).resizable()
                } else {
                    Image(systemName: "app.dashed").resizable().foregroundStyle(.secondary)
                }
            }
            .frame(width: 40, height: 40)
            .clipShape(RoundedRectangle(cornerRadius: 9))

            VStack(alignment: .leading) {
                Text(item.app.name).font(.headline)
                Text("Version \(item.app.version)").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing) {
                Text(remaining).font(.headline).foregroundStyle(tint)
                Text(item.expires?.formatted(date: .abbreviated, time: .shortened)
                     ?? "No matching profile")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private var days: Int? {
        item.expires.map { ExpiryMatcher.daysLeft(until: $0, from: .now) }
    }

    private var remaining: String {
        guard let expires = item.expires, let days else { return "Unknown" }
        if expires <= .now { return "Expired" }
        return days == 0 ? "Expires today" : "\(days) day\(days == 1 ? "" : "s") left"
    }

    private var tint: Color {
        guard let expires = item.expires, let days else { return .secondary }
        if expires <= .now || days <= 1 { return .red }
        return days <= 7 ? .orange : .primary
    }
}
