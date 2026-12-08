import SwiftUI
import UserNotifications

@main
struct OverloadApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = Store()
    @StateObject private var timer = RestTimer()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(timer)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    /// Show the "rest over" banner and sound even while the app is open.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}

enum Theme {
    static let accent = Color(red: 1.0, green: 0.42, blue: 0.21)
    static let hot = Color(red: 1.0, green: 0.23, blue: 0.37)
    static let gradient = LinearGradient(colors: [Color(red: 1.0, green: 0.6, blue: 0.2), hot],
                                         startPoint: .topLeading, endPoint: .bottomTrailing)
    static let card = Color(white: 0.11)
    static let field = Color(white: 0.17)
}

extension View {
    func card(padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

func fmt(_ value: Double) -> String {
    value.formatted(.number.precision(.fractionLength(0...2)))
}

func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

func durationString(_ t: TimeInterval) -> String {
    let m = Int(t) / 60
    return m >= 60 ? "\(m / 60)h \(m % 60)m" : "\(m) min"
}

struct RootView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        TabView {
            HomeView().tabItem { Label("Train", systemImage: "flame.fill") }
            HistoryView().tabItem { Label("Progress", systemImage: "chart.xyaxis.line") }
            RoutinesView().tabItem { Label("Routines", systemImage: "list.bullet.rectangle.portrait") }
            SettingsView().tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
        .fullScreenCover(isPresented: Binding(
            get: { store.data.active != nil || store.summary != nil },
            set: { _ in })) {
            Group {
                if store.data.active != nil {
                    WorkoutView()
                } else if let w = store.summary {
                    SummaryView(workout: w)
                }
            }
            .preferredColorScheme(.dark)
        }
        .onAppear { RestTimer.requestPermission() }
    }
}
