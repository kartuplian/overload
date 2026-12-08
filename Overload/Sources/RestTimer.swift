import Foundation
import UIKit
import UserNotifications

/// Rest timer based on an end date, so it stays correct while the app is in the background.
/// A local notification fires when the rest is over, even if the phone is locked.
@MainActor
final class RestTimer: ObservableObject {
    @Published private(set) var endDate: Date?
    @Published private(set) var total: TimeInterval = 0
    private var ticker: Timer?

    var isRunning: Bool { endDate != nil }

    func start(seconds: Int) {
        guard seconds > 0 else { return }
        total = TimeInterval(seconds)
        endDate = Date().addingTimeInterval(total)
        schedule()
        startTicking()
    }

    func add(_ seconds: TimeInterval) {
        guard let end = endDate else { return }
        let newEnd = max(Date().addingTimeInterval(1), end.addingTimeInterval(seconds))
        endDate = newEnd
        total = max(total, newEnd.timeIntervalSinceNow)
        schedule()
    }

    func stop() {
        endDate = nil
        ticker?.invalidate()
        ticker = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["rest"])
    }

    private func startTicking() {
        ticker?.invalidate()
        ticker = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.check() }
        }
    }

    private func check() {
        guard let end = endDate else { return }
        if Date() >= end {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            endDate = nil
            ticker?.invalidate()
            ticker = nil
        }
    }

    private func schedule() {
        guard let end = endDate else { return }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["rest"])
        let content = UNMutableNotificationContent()
        content.title = "Rest over"
        content.body = "Time for your next set 💪"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, end.timeIntervalSinceNow), repeats: false)
        center.add(UNNotificationRequest(identifier: "rest", content: content, trigger: trigger))
    }

    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }
}
