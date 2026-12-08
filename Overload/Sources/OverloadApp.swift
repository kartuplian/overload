import SwiftUI
import UIKit
import UserNotifications

@main
struct OverloadApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = Store()
    @StateObject private var timer = RestTimer()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(timer)
                .tint(Theme.ink)
                .preferredColorScheme(store.data.settings.appearance.colorScheme)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { store.saveNow() }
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

enum AppTab: CaseIterable {
    case home, progress, routines, settings

    var icon: String {
        switch self {
        case .home: return "house"
        case .progress: return "chart.bar"
        case .routines: return "square.grid.2x2"
        case .settings: return "gearshape"
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var timer: RestTimer
    @State private var tab: AppTab = .home
    /// While a workout is open the tabs sit behind it; taking them out of the view tree
    /// stops them redrawing on every keystroke in the workout.
    @State private var tabsHidden = false

    var body: some View {
        Group {
            if tabsHidden {
                Theme.bg.ignoresSafeArea()
            } else {
                ZStack {
                    HomeView().tabVisible(tab == .home)
                    ProgressTab().tabVisible(tab == .progress)
                    RoutinesView().tabVisible(tab == .routines)
                    SettingsView().tabVisible(tab == .settings)
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    TabBar(selection: $tab)
                }
            }
        }
        .onAppear { tabsHidden = store.data.active != nil }
        .onChange(of: store.data.active != nil) { _, isActive in
            if isActive {
                Task {
                    try? await Task.sleep(nanoseconds: 700_000_000) // let the workout screen finish sliding in
                    if store.data.active != nil { tabsHidden = true }
                }
            } else {
                tabsHidden = false
            }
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
            .environmentObject(store)
            .environmentObject(timer)
            .tint(Theme.ink)
            .preferredColorScheme(store.data.settings.appearance.colorScheme)
        }
        .onAppear { RestTimer.requestPermission() }
    }
}

/// Minimal icon-only tab bar with a dot under the active tab.
struct TabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                let selected = selection == tab
                Button {
                    if !selected { UISelectionFeedbackGenerator().selectionChanged() }
                    selection = tab
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: selected ? "\(tab.icon).fill" : tab.icon)
                            .font(.system(size: 19, weight: .semibold))
                            .frame(height: 24)
                        Circle()
                            .frame(width: 4, height: 4)
                            .opacity(selected ? 1 : 0)
                    }
                    .foregroundStyle(selected ? Theme.ink : Theme.faint)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.bottom, 2)
        .background(.bar)
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.ink.opacity(0.07)).frame(height: 0.5)
        }
    }
}
