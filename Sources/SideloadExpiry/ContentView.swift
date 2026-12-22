import SideloadCore
import SwiftUI

struct ContentView: View {
    @Bindable var model: AppModel
    @State private var showHidden = false

    private var visible: [AppExpiry] {
        model.apps.filter { showHidden || !model.hidden.contains($0.id) }
    }

    var body: some View {
        VStack(spacing: 0) {
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            footer.padding(10)
        }
        .toolbar {
            Picker("Device", selection: $model.selectedDevice) {
                ForEach(model.devices) { Text($0.name).tag($0.id) }
            }
            Button("Refresh", systemImage: "arrow.clockwise") { Task { await model.refresh() } }
                .keyboardShortcut("r")
                .disabled(model.isLoading)
        }
        // Scans at launch and after a device change, waiting for any scan already running.
        .task(id: "\(model.selectedDevice)|\(model.isLoading)") {
            if !model.isLoading, model.scannedDevice != model.selectedDevice { await model.refresh() }
        }
        .onChange(of: model.hidden) { Task { await model.updateReminders() } }
        .onChange(of: model.leadDays) { Task { await model.updateReminders() } }
    }

    @ViewBuilder private var content: some View {
        if let error = model.error {
            ContentUnavailableView(
                "Can't reach the device", systemImage: "iphone.slash", description: Text(error))
        } else if model.apps.isEmpty, model.isLoading {
            ProgressView("Reading apps…")
        } else if visible.isEmpty {
            ContentUnavailableView("No sideloaded apps to show", systemImage: "app.dashed")
        } else {
            List(visible) { item in
                let isHidden = model.hidden.contains(item.id)
                AppRow(item: item, icon: model.icons[item.id])
                    .opacity(isHidden ? 0.45 : 1)
                    .contextMenu {
                        Button(isHidden ? "Unhide" : "Hide") {
                            model.hidden.formSymmetricDifference([item.id])
                        }
                    }
            }
        }
    }

    private var footer: some View {
        HStack {
            Stepper("Notify \(model.leadDays) day\(model.leadDays == 1 ? "" : "s") before",
                    value: $model.leadDays, in: 1...30)
            Spacer()
            if model.isLoading { ProgressView().controlSize(.small) }
            Toggle("Show hidden", isOn: $showHidden)
        }
    }
}
