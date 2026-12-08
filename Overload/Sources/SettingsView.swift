import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @State private var importing = false
    @State private var pendingImport: URL?
    @State private var message: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper("Weekly goal: \(store.data.settings.weeklyGoal) workouts",
                            value: $store.data.settings.weeklyGoal, in: 1...7)
                } header: {
                    Text("Streak")
                } footer: {
                    Text("Your streak grows by one each week you hit this goal.")
                }

                Section("Units") {
                    Picker("Weight unit", selection: $store.data.settings.unit) {
                        Text("kg").tag("kg")
                        Text("lb").tag("lb")
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    ShareLink(item: store.backupFileURL()) {
                        Label("Export backup", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        importing = true
                    } label: {
                        Label("Restore from backup", systemImage: "square.and.arrow.down")
                    }
                } header: {
                    Text("Backup")
                } footer: {
                    Text("Your data stays on this iPhone and survives the weekly AltStore refresh. It's only lost if you delete the app, so save a backup to Files now and then.")
                }

                Section {
                    LabeledContent("Workouts logged", value: "\(store.data.workouts.count)")
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                }
            }
            .navigationTitle("Settings")
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                if case .success(let url) = result { pendingImport = url }
            }
            .alert("Replace all data?", isPresented: Binding(get: { pendingImport != nil },
                                                             set: { if !$0 { pendingImport = nil } })) {
                Button("Replace", role: .destructive) {
                    guard let url = pendingImport else { return }
                    do {
                        try store.importBackup(from: url)
                        message = "Backup restored."
                    } catch {
                        message = "That file couldn't be read as an Overload backup."
                    }
                    pendingImport = nil
                }
                Button("Cancel", role: .cancel) { pendingImport = nil }
            } message: {
                Text("Everything in the app will be replaced with the backup.")
            }
            .alert(message ?? "", isPresented: Binding(get: { message != nil },
                                                       set: { if !$0 { message = nil } })) {
                Button("OK") { message = nil }
            }
        }
    }
}
