import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var showStreak = false

    var body: some View {
        let streak = store.streak
        let next = store.nextRoutine
        let others = store.data.routines.filter { $0.id != next?.id }
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header(streak)
                WeekStrip()
                if let next {
                    HeroCard(routine: next, streak: streak)
                } else {
                    Text("Create a routine in the Routines tab to get started.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                        .card(20)
                }
                if !others.isEmpty {
                    VStack(spacing: 10) {
                        ForEach(others) { r in
                            RoutineCard(routine: r)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(Theme.bg)
        .sheet(isPresented: $showStreak) {
            StreakSheet()
                .environmentObject(store)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func header(_ s: StreakInfo) -> some View {
        HStack(alignment: .center) {
            greeting
                .font(.system(size: 28, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer()
            Button { showStreak = true } label: {
                HStack(spacing: 5) {
                    Text("\(s.current)")
                        .font(.system(size: 20, weight: .bold))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Image(systemName: "flame.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(s.current > 0 ? (s.atRisk ? Theme.red : Theme.ink) : Theme.faint)
                }
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(Theme.surface, in: Capsule())
            }
            .buttonStyle(PressableStyle())
        }
        .padding(.top, 8)
    }

    private var greeting: Text {
        let name = store.data.settings.name.trimmingCharacters(in: .whitespaces)
        if name.isEmpty {
            let h = Calendar.current.component(.hour, from: .now)
            let word = h < 5 ? "Late session" : h < 12 ? "Good morning" : h < 18 ? "Let's lift" : "Good evening"
            return Text(word)
        }
        return Text("Hey, ").foregroundColor(Theme.faint) + Text(name)
    }
}

/// Mon–Sun with today's weekday in red and a dot over every day you trained.
struct WeekStrip: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let trained = store.workoutDays
        let today = store.day(.now)
        HStack(spacing: 0) {
            ForEach(store.currentWeekDays, id: \.self) { d in
                let isToday = d == today
                let did = trained.contains(d)
                VStack(spacing: 6) {
                    Circle()
                        .fill(did ? Theme.ink : Color.clear)
                        .frame(width: 5, height: 5)
                    Text(d.formatted(.dateTime.day()))
                        .font(.system(size: 17, weight: isToday ? .bold : .medium))
                        .monospacedDigit()
                        .foregroundStyle(isToday || did ? Theme.ink : (d > today ? Theme.ghost : Theme.faint))
                    Text(d.formatted(.dateTime.weekday(.short)))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isToday ? Theme.red : Theme.faint)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

struct HeroCard: View {
    @EnvironmentObject var store: Store
    let routine: Routine
    let streak: StreakInfo

    var body: some View {
        let goal = store.data.settings.weeklyGoal
        let done = streak.daysThisWeek
        Button { store.start(routine) } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(streak.trainedToday ? Theme.green : Theme.red)
                                .frame(width: 6, height: 6)
                            Text(streak.trainedToday ? "Done today · up next" : "Today · \(store.estimatedMinutes(routine)) min")
                        }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        Text(routine.name)
                            .font(.system(size: 30, weight: .bold))
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 12)
                    Text(store.number(of: routine))
                        .font(.system(size: 54, weight: .heavy))
                        .monospacedDigit()
                }
                Text(routine.exercises.map(\.name).joined(separator: " · "))
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .padding(.top, 10)
                Spacer(minLength: 24)
                HStack(alignment: .bottom, spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(weekText(done: done, goal: goal))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.75))
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        HStack(spacing: 5) {
                            ForEach(0..<goal, id: \.self) { i in
                                Capsule()
                                    .fill(i < done ? Color.white : Color.white.opacity(0.18))
                                    .frame(height: 4)
                            }
                        }
                    }
                    Image(systemName: "play.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 50, height: 50)
                        .background(Color.white, in: Circle())
                }
            }
            .foregroundStyle(.white)
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 240, alignment: .topLeading)
            .background(HeroBackground())
            .shadow(color: .black.opacity(0.18), radius: 18, y: 10)
        }
        .buttonStyle(PressableStyle())
    }

    private func weekText(done: Int, goal: Int) -> String {
        if done >= goal { return "Week complete · \(done) of \(goal) days" }
        var text = "\(done) of \(goal) training days this week"
        if streak.current > 0 && !streak.trainedToday {
            text += streak.restLeftThisWeek > 0 ? " · rest day available" : " · train today to keep your streak"
        }
        return text
    }
}

struct RoutineCard: View {
    @EnvironmentObject var store: Store
    let routine: Routine

    var body: some View {
        Button { store.start(routine) } label: {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(routine.name)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(Theme.ink)
                    Text("\(routine.exercises.count) exercises · \(store.estimatedMinutes(routine)) min")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(store.number(of: routine))
                    .font(.system(size: 44, weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(Theme.ghost)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(PressableStyle())
    }
}

struct StreakSheet: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let s = store.streak
        let goal = store.data.settings.weeklyGoal
        ScrollView {
            VStack(spacing: 22) {
                VStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(s.current > 0 ? (s.atRisk ? Theme.red : Theme.ink) : Theme.faint)
                    Text("\(s.current)")
                        .font(.system(size: 72, weight: .heavy))
                        .monospacedDigit()
                    Text("day streak")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                }
                .padding(.top, 26)

                HStack(spacing: 10) {
                    stat("\(s.best)", "Best")
                    stat("\(s.daysThisWeek)/\(goal)", "This week")
                    stat("\(s.restLeftThisWeek)", s.restLeftThisWeek == 1 ? "Rest day left" : "Rest days left")
                }

                Heatmap()

                Text(explanation(goal: goal, allowance: s.restAllowance))
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }
            .padding(20)
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .monospacedDigit()
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func explanation(goal: Int, allowance: Int) -> String {
        if allowance == 0 {
            return "You train every day, so any day without a workout ends the streak."
        }
        let days = allowance == 1 ? "1 rest day" : "\(allowance) rest days"
        return "You train \(goal) days a week, so you get \(days) per week that won't break your streak. Taking more rest days than that in one week ends it."
    }
}

/// Last 18 weeks, one square per day.
struct Heatmap: View {
    @EnvironmentObject var store: Store
    private let weeks = 18

    var body: some View {
        let days = store.workoutDays
        let today = store.day(.now)
        let thisWeek = store.weekStart(.now)
        let cal = store.calendar
        VStack(alignment: .leading, spacing: 10) {
            Text("Last \(weeks) weeks")
                .font(.system(size: 14, weight: .semibold))
            HStack(spacing: 4) {
                ForEach(0..<weeks, id: \.self) { col in
                    let start = cal.date(byAdding: .weekOfYear, value: col - (weeks - 1), to: thisWeek) ?? thisWeek
                    VStack(spacing: 4) {
                        ForEach(0..<7, id: \.self) { row in
                            let d = cal.date(byAdding: .day, value: row, to: start) ?? start
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(d > today ? Color.clear : (days.contains(d) ? Theme.ink : Theme.field))
                                .aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
            }
        }
        .card()
    }
}
