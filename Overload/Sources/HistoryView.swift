import SwiftUI
import Charts

struct WeekBar: Identifiable {
    var id: Date { week }
    let week: Date
    let count: Int
}

struct HistoryView: View {
    @EnvironmentObject var store: Store

    private var weeks: [WeekBar] {
        let counts = store.weekCounts
        let now = store.weekStart(.now)
        return (0..<12).reversed().compactMap { back in
            guard let w = store.calendar.date(byAdding: .weekOfYear, value: -back, to: now) else { return nil }
            return WeekBar(week: w, count: counts[w] ?? 0)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Workouts per week").font(.headline)
                        Chart {
                            ForEach(weeks) { w in
                                BarMark(x: .value("Week", w.week, unit: .weekOfYear),
                                        y: .value("Workouts", w.count))
                                    .foregroundStyle(w.count >= store.data.settings.weeklyGoal
                                                     ? AnyShapeStyle(Theme.gradient)
                                                     : AnyShapeStyle(Color.white.opacity(0.25)))
                                    .cornerRadius(5)
                            }
                            RuleMark(y: .value("Goal", store.data.settings.weeklyGoal))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                .foregroundStyle(.secondary)
                        }
                        .chartXAxis {
                            AxisMarks(values: .stride(by: .weekOfYear, count: 3)) { _ in
                                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                            }
                        }
                        .frame(height: 150)
                    }
                    .padding(.vertical, 6)
                }

                Section("Exercises") {
                    ForEach(store.data.routines) { routine in
                        ForEach(routine.exercises) { ex in
                            NavigationLink {
                                ExerciseProgressView(templateID: ex.id, name: ex.name)
                            } label: {
                                HStack {
                                    Text(ex.name)
                                    Spacer()
                                    Text("\(fmt(ex.weight)) \(store.data.settings.unit)")
                                        .foregroundStyle(.secondary)
                                        .monospacedDigit()
                                }
                            }
                        }
                    }
                }

                Section("Workouts") {
                    if store.data.workouts.isEmpty {
                        Text("No workouts yet. Your first one is waiting on the Train tab.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(store.data.workouts) { w in
                        NavigationLink {
                            WorkoutDetailView(workout: w)
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(w.routineName).font(.headline)
                                    if w.exercises.contains(where: \.leveledUp) {
                                        Image(systemName: "arrow.up.circle.fill").foregroundStyle(Theme.accent)
                                    }
                                }
                                Text("\(w.start.formatted(date: .abbreviated, time: .shortened)) · \(w.doneSets) sets · \(durationString(w.duration))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { idx in
                        store.data.workouts.remove(atOffsets: idx)
                    }
                }
            }
            .navigationTitle("Progress")
        }
    }
}

struct ExerciseProgressView: View {
    @EnvironmentObject var store: Store
    let templateID: UUID
    let name: String

    var body: some View {
        let points = store.history(for: templateID)
        let unit = store.data.settings.unit
        List {
            Section {
                if points.count < 2 {
                    Text("Log this exercise a couple of times to see your progress chart.")
                        .foregroundStyle(.secondary)
                } else {
                    Chart(points) { p in
                        AreaMark(x: .value("Date", p.date), y: .value("Weight", p.weight))
                            .foregroundStyle(LinearGradient(colors: [Theme.accent.opacity(0.35), Theme.accent.opacity(0.02)],
                                                            startPoint: .top, endPoint: .bottom))
                            .interpolationMethod(.monotone)
                        LineMark(x: .value("Date", p.date), y: .value("Weight", p.weight))
                            .foregroundStyle(Theme.accent)
                            .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                            .interpolationMethod(.monotone)
                        PointMark(x: .value("Date", p.date), y: .value("Weight", p.weight))
                            .foregroundStyle(Theme.accent)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 220)
                    .padding(.vertical, 8)
                }
            } header: {
                Text("Working weight (\(unit))")
            }

            Section("Sessions") {
                ForEach(store.data.workouts) { w in
                    if let e = w.exercises.first(where: { $0.templateID == templateID }) {
                        HStack {
                            Text(w.start.formatted(date: .abbreviated, time: .omitted))
                            if e.leveledUp {
                                Image(systemName: "arrow.up.circle.fill").foregroundStyle(Theme.accent)
                            }
                            Spacer()
                            Text(e.doneSets.map { "\(fmt($0.weight))×\($0.reps)" }.joined(separator: "  "))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(name)
    }
}

struct WorkoutDetailView: View {
    @EnvironmentObject var store: Store
    let workout: Workout

    var body: some View {
        let unit = store.data.settings.unit
        List {
            Section {
                LabeledContent("Date", value: workout.start.formatted(date: .long, time: .shortened))
                LabeledContent("Duration", value: durationString(workout.duration))
                LabeledContent("Volume", value: "\(fmt(workout.volume)) \(unit)")
            }
            ForEach(workout.exercises) { ex in
                Section {
                    ForEach(Array(ex.doneSets.enumerated()), id: \.offset) { i, s in
                        HStack {
                            Text("Set \(i + 1)").foregroundStyle(.secondary)
                            Spacer()
                            Text("\(fmt(s.weight)) \(unit) × \(s.reps)").monospacedDigit()
                        }
                    }
                } header: {
                    HStack {
                        Text(ex.name)
                        if ex.leveledUp {
                            Text("LEVEL UP").font(.caption2.bold()).foregroundStyle(Theme.accent)
                        }
                    }
                }
            }
        }
        .navigationTitle(workout.routineName)
    }
}
