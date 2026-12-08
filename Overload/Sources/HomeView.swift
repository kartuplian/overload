import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    StreakCard()
                    if let next = store.nextRoutine {
                        NextUpCard(routine: next)
                    }
                    if store.data.routines.count > 1 {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Or pick a routine")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .padding(.leading, 4)
                            ForEach(store.data.routines) { r in
                                Button { store.start(r) } label: { RoutineRow(routine: r) }
                                    .buttonStyle(.plain)
                            }
                        }
                        .padding(.top, 6)
                    }
                }
                .padding()
            }
            .navigationTitle(greeting)
        }
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: .now)
        switch h {
        case 5..<12: return "Good morning"
        case 12..<18: return "Let's lift"
        default: return "Good evening"
        }
    }
}

struct StreakCard: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let goal = store.data.settings.weeklyGoal
        let done = store.workoutsThisWeek
        let streak = store.streakWeeks
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 14) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 46))
                    .foregroundStyle(streak > 0 ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Color.gray.opacity(0.4)))
                    .symbolEffect(.bounce, value: streak)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(streak)")
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .contentTransition(.numericText())
                    Text(streak == 1 ? "week streak" : "week streak")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Best").font(.caption).foregroundStyle(.secondary)
                    Text("\(max(store.bestStreak, streak))")
                        .font(.title3.bold())
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    ForEach(0..<goal, id: \.self) { i in
                        Capsule()
                            .fill(i < done ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Color.white.opacity(0.1)))
                            .frame(height: 10)
                    }
                }
                Text(statusText(done: done, goal: goal, streak: streak))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .card(padding: 20)
    }

    private func statusText(done: Int, goal: Int, streak: Int) -> String {
        if done >= goal { return "Week done ✅ \(done) of \(goal) workouts. Anything extra is a bonus." }
        let left = goal - done
        let verb = streak > 0 ? "to keep your streak" : "to start a streak"
        return "\(done) of \(goal) this week · \(left) more \(verb)"
    }
}

struct NextUpCard: View {
    @EnvironmentObject var store: Store
    let routine: Routine

    var body: some View {
        Button { store.start(routine) } label: {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("NEXT UP")
                        .font(.caption.weight(.heavy))
                        .tracking(1.5)
                        .opacity(0.85)
                    Spacer()
                    Image(systemName: routine.symbol)
                        .font(.title2)
                }
                Text(routine.name)
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.leading)
                Text(routine.exercises.map(\.name).joined(separator: " · "))
                    .font(.footnote)
                    .opacity(0.85)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                HStack {
                    Image(systemName: "play.fill")
                    Text("Start workout").fontWeight(.bold)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(.black.opacity(0.25), in: Capsule())
                .padding(.top, 4)
            }
            .foregroundStyle(.white)
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .shadow(color: Theme.hot.opacity(0.35), radius: 18, y: 8)
        }
        .buttonStyle(.plain)
    }
}

struct RoutineRow: View {
    let routine: Routine

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: routine.symbol)
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .frame(width: 44, height: 44)
                .background(Theme.accent.opacity(0.15), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(routine.name).font(.headline)
                Text("\(routine.exercises.count) exercises")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "play.circle.fill")
                .font(.title2)
                .foregroundStyle(.secondary)
        }
        .card(padding: 12)
    }
}
