import SwiftUI
import UIKit

struct SummaryView: View {
    @EnvironmentObject var store: Store
    let workout: Workout
    @State private var appeared = false

    var body: some View {
        let unit = store.data.settings.unit
        let levelUps = workout.exercises.filter(\.leveledUp)
        let prs = workout.exercises.filter { store.isPR($0, in: workout) }
        let streak = store.streak
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("WORKOUT COMPLETE")
                            .font(.system(size: 12, weight: .semibold))
                            .tracking(1.4)
                            .foregroundStyle(.white.opacity(0.55))
                        Spacer()
                        HStack(spacing: 4) {
                            Text("\(streak.current)").monospacedDigit()
                            Image(systemName: "flame.fill")
                        }
                        .font(.system(size: 17, weight: .bold))
                    }
                    Text(workout.routineName)
                        .font(.system(size: 34, weight: .bold))
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                    HStack(spacing: 0) {
                        heroStat(durationString(workout.duration), "Time")
                        heroStat("\(workout.doneSets)", "Sets")
                        heroStat(compact(workout.volume), "Volume (\(unit))")
                    }
                    .padding(.top, 10)
                }
                .foregroundStyle(.white)
                .padding(22)
                .background(HeroBackground())
                .scaleEffect(appeared ? 1 : 0.94)
                .opacity(appeared ? 1 : 0)

                if !levelUps.isEmpty {
                    section("Leveled up", icon: "arrow.up.circle.fill", tint: Theme.green) {
                        ForEach(levelUps) { ex in
                            row(ex.name, "\(fmt(ex.workingWeight)) → \(fmt(ex.workingWeight + ex.increment)) \(unit)")
                        }
                        Text("These start heavier next time.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                }

                if !prs.isEmpty {
                    section("Personal records", icon: "trophy.fill", tint: Theme.ink) {
                        ForEach(prs) { ex in
                            row(ex.name, "est. 1RM \(fmt(ex.bestE1RM.rounded())) \(unit)")
                        }
                    }
                }

                Text(streakLine(streak))
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)

                PrimaryButton(title: "Done") { store.summary = nil }
                    .padding(.top, 4)
            }
            .padding(20)
            .padding(.top, 24)
        }
        .background(Theme.bg)
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(duration: 0.55, bounce: 0.35)) { appeared = true }
        }
    }

    private func heroStat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func section<Content: View>(_ title: String, icon: String, tint: Color,
                                         @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
            content()
        }
        .card(18)
    }

    private func row(_ name: String, _ value: String) -> some View {
        HStack {
            Text(name).font(.system(size: 15))
            Spacer()
            Text(value)
                .font(.system(size: 15, weight: .semibold))
                .monospacedDigit()
        }
    }

    private func streakLine(_ s: StreakInfo) -> String {
        let goal = store.data.settings.weeklyGoal
        if s.daysThisWeek >= goal { return "Day \(s.current) of your streak. That's your \(goal) training days done this week." }
        let left = goal - s.daysThisWeek
        return "Day \(s.current) of your streak · \(left) more training \(left == 1 ? "day" : "days") this week."
    }
}
