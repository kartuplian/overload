import SwiftUI
import UniformTypeIdentifiers

/// The backup file is only written when you actually share it.
struct BackupFile: Transferable {
    let data: AppData

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .json) { backup in
            let stamp = Date.now.formatted(.iso8601.year().month().day())
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("Overload-Backup-\(stamp).json")
            let raw = try JSONEncoder.app.encode(backup.data)
            try raw.write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @State private var importing = false
    @State private var pendingImport: URL?
    @State private var message: String?

    var body: some View {
        let goal = store.data.settings.weeklyGoal
        let rest = 7 - goal
        NavigationStack {
            Form {
                Section("Profile") {
                    TextField("Your name", text: $store.data.settings.name)
                        .textInputAutocapitalization(.words)
                }

                Section {
                    Stepper("Training days per week: \(goal)",
                            value: $store.data.settings.weeklyGoal, in: 1...7)
                } header: {
                    Text("Streak")
                } footer: {
                    Text(rest == 0
                         ? "Every day without a workout ends your streak."
                         : "You get \(rest) rest \(rest == 1 ? "day" : "days") per week that won't break your streak.")
                }

                Section("Units") {
                    Picker("Weight unit", selection: $store.data.settings.unit) {
                        Text("kg").tag("kg")
                        Text("lb").tag("lb")
                    }
                    .pickerStyle(.segmented)
                }

                Section("Appearance") {
                    Picker("Appearance", selection: $store.data.settings.appearance) {
                        ForEach(Appearance.allCases) { a in
                            Text(a.title).tag(a)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    ShareLink(item: BackupFile(data: store.data), preview: SharePreview("Overload backup")) {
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
                    LabeledContent("Version",
                                   value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { hideKeyboard() }.bold()
                }
            }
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
