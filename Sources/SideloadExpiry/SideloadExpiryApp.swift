import SwiftUI

@main
struct SideloadExpiryApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        Window("Sideload Expiry", id: "main") {
            ContentView(model: model)
                .frame(minWidth: 520, minHeight: 360)
        }
        .defaultSize(width: 620, height: 520)
    }
}
