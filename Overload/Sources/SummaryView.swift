import SwiftUI

struct SummaryView: View {
    @EnvironmentObject var store: Store
    let workout: Workout
    @State private var appeared = false

    var body: some View {
        let unit = store.data.settings.unit
        let levelUps = workout.exercises.filter(\.leveledUp)
        let prs = workout.exercises.filter { store.isPR($0, in: workout) }
        ScrollView {
            VStack(spacing: 22) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 84))
                    .foregroundStyle(Theme.gradient)
                    .scaleEffect(appeared ? 1 : 0.3)
                    .opacity(appeared ? 1 : 0)
                    .padding(.top, 40)

                VStack(spacing: 6) {
                    Text("Workout done!")
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                    Text("\(store.streakWeeks)-week streak · \(store.workoutsThisWeek)/\(store.data.settings.weeklyGoal) this week")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 12) {
                    stat(durationString(workout.duration), "Time")
                    stat("\(workout.doneSets)", "Sets")
                    stat("\(fmt(workout.volume)) \(unit)", "Volume")
                }

                if !levelUps.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Leveled up", systemImage: "arrow.up.circle.fill")
                            .font(.headline)
                            .foregroundStyle(Theme.accent)
                        ForEach(levelUps) { ex in
                            HStack {
                                Text(ex.name)
                                Spacer()
                                Text("\(fmt(ex.workingWeight)) →")
                                    .foregroundStyle(.secondary)
                                Text("\(fmt(ex.workingWeight + ex.increment)) \(unit)").bold()
                            }
                            .font(.subheadline)
                        }
                        Text("Next time these start heavier. Earned it.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .card()
                }

                if !prs.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("New personal records", systemImage: "trophy.fill")
                            .font(.headline)
                            .foregroundStyle(.yellow)
                        ForEach(prs) { ex in
                            HStack {
                                Text(ex.name)
                                Spacer()
                                Text("est. 1RM \(fmt(ex.bestE1RM.rounded())) \(unit)").bold()
                            }
                            .font(.subheadline)
                        }
                    }
                    .card()
                }

                Button {
                    store.summary = nil
                } label: {
                    Text("Done")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .padding(.top, 8)
            }
            .padding()
        }
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(duration: 0.6, bounce: 0.5)) { appeared = true }
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline.monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
