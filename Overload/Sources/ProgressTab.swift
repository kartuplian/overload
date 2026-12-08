import SwiftUI
import Charts

struct ProgressTab: View {
    @EnvironmentObject var store: Store
    @State private var showExercises = false
    @State private var range: TimeRange = .quarter
    @State private var exerciseID: UUID?
    @State private var metric: Metric = .e1rm

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 16) {
                        modeButton("Overview", selected: !showExercises) { showExercises = false }
                        modeButton("Exercises", selected: showExercises) { showExercises = true }
                        Spacer()
                    }
                    .padding(.top, 8)

                    RangePicker(range: $range)

                    if showExercises { exercises } else { overview }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .background(Theme.bg)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Workout.self) { w in
                WorkoutDetailView(workout: w)
            }
        }
    }

    private func modeButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy) { action() }
        } label: {
            Text(title)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(selected ? Theme.ink : Theme.ghost)
        }
        .buttonStyle(.plain)
    }

    // MARK: Overview

    private var overview: some View {
        let list = store.workouts(in: range)
        let bars = store.weekBars(in: range)
        let goal = store.data.settings.weeklyGoal
        let unit = store.data.settings.unit
        return VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                StatTile(value: "\(list.count)", label: "Workouts")
                StatTile(value: compact(list.reduce(0) { $0 + $1.volume }), label: "Volume \(unit)")
                StatTile(value: "\(store.streak.best)", label: "Best streak")
            }

            VStack(alignment: .leading, spacing: 14) {
                Text("Training days per week")
                    .font(.system(size: 15, weight: .semibold))
                Chart {
                    ForEach(bars) { b in
                        BarMark(x: .value("Week", b.week, unit: .weekOfYear),
                                y: .value("Days", b.count))
                            .foregroundStyle(b.count >= goal ? Theme.ink : Theme.ghost)
                            .cornerRadius(4)
                    }
                    RuleMark(y: .value("Goal", goal))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 4]))
                        .foregroundStyle(Theme.red)
                }
                .chartYScale(domain: 0...7)
                .chartYAxis {
                    AxisMarks(position: .trailing, values: [0, 3, 6])
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    }
                }
                .frame(height: 170)
            }
            .card(18)

            VStack(alignment: .leading, spacing: 10) {
                Text("Workouts")
                    .font(.system(size: 15, weight: .semibold))
                if list.isEmpty {
                    Text("Nothing logged in this period yet.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                }
                ForEach(list.prefix(40)) { w in
                    NavigationLink(value: w) {
                        WorkoutRow(workout: w)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
    }

    // MARK: Exercises

    private var exercises: some View {
        let templates = store.allTemplates
        let selected = templates.first { $0.id == exerciseID } ?? templates.first
        let unit = store.data.settings.unit
        return VStack(alignment: .leading, spacing: 16) {
            if let ex = selected {
                let points = store.points(for: ex.id, metric: metric, range: range)
                let latest = points.last?.value ?? (metric == .weight ? ex.weight : 0)
                let firstValue = points.first?.value ?? latest
                let change = firstValue > 0 ? (latest - firstValue) / firstValue * 100 : 0

                Menu {
                    ForEach(templates) { t in
                        Button(t.name) { exerciseID = t.id }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(ex.name).font(.system(size: 20, weight: .bold))
                        Image(systemName: "chevron.down").font(.system(size: 13, weight: .bold))
                    }
                    .foregroundStyle(Theme.ink)
                }

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(metric == .reps ? "\(Int(latest))" : latest.formatted(.number.precision(.fractionLength(0...1))))
                        .font(.system(size: 46, weight: .bold))
                        .monospacedDigit()
                    Text(metric == .reps ? "reps" : unit)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                    if points.count > 1 && abs(change) >= 0.05 {
                        HStack(spacing: 3) {
                            Image(systemName: change > 0 ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                                .font(.system(size: 9))
                            Text("\(abs(change).formatted(.number.precision(.fractionLength(1)))) %")
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(change > 0 ? Theme.green : Theme.red)
                    }
                }

                HStack(spacing: 18) {
                    ForEach(Metric.allCases) { m in
                        Button { withAnimation(.snappy) { metric = m } } label: {
                            Text(m.title)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(metric == m ? Theme.ink : Theme.faint)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Group {
                    if points.count < 2 {
                        Text("Log \(ex.name) a couple of times to see your progress line.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity, minHeight: 200)
                    } else {
                        Chart(points) { p in
                            LineMark(x: .value("Date", p.date), y: .value("Value", p.value))
                                .interpolationMethod(.stepEnd)
                                .foregroundStyle(Theme.ink)
                                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                            PointMark(x: .value("Date", p.date), y: .value("Value", p.value))
                                .foregroundStyle(Theme.ink)
                                .symbolSize(26)
                        }
                        .chartYScale(domain: .automatic(includesZero: false))
                        .chartYAxis { AxisMarks(position: .trailing) }
                        .frame(height: 230)
                    }
                }
                .padding(.vertical, 6)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Sessions")
                        .font(.system(size: 15, weight: .semibold))
                    ForEach(store.workouts(in: range)) { w in
                        if let e = w.exercises.first(where: { $0.templateID == ex.id }) {
                            HStack {
                                Text(w.start.formatted(.dateTime.day().month(.abbreviated)))
                                    .font(.system(size: 14, weight: .semibold))
                                    .frame(width: 64, alignment: .leading)
                                if e.leveledUp {
                                    Image(systemName: "arrow.up.circle.fill")
                                        .font(.system(size: 13))
                                        .foregroundStyle(Theme.green)
                                }
                                Spacer()
                                Text(e.doneSets.map { "\(fmt($0.weight))×\($0.reps)" }.joined(separator: "  "))
                                    .font(.system(size: 13).monospacedDigit())
                                    .foregroundStyle(Theme.muted)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .card(18)
            } else {
                Text("Add exercises to a routine to see them here.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
            }
        }
    }
}

struct RangePicker: View {
    @Binding var range: TimeRange

    var body: some View {
        HStack(spacing: 6) {
            ForEach(TimeRange.allCases) { r in
                Button { withAnimation(.snappy) { range = r } } label: {
                    Text(r.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(range == r ? Theme.ink : Theme.faint)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(range == r ? Theme.surface : Color.clear, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct StatTile: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct WorkoutRow: View {
    @EnvironmentObject var store: Store
    let workout: Workout

    var body: some View {
        HStack(spacing: 14) {
            VStack(spacing: 0) {
                Text(workout.start.formatted(.dateTime.day()))
                    .font(.system(size: 20, weight: .bold))
                    .monospacedDigit()
                Text(workout.start.formatted(.dateTime.month(.abbreviated)))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.muted)
                    .textCase(.uppercase)
            }
            .frame(width: 44)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(workout.routineName)
                        .font(.system(size: 16, weight: .semibold))
                    if workout.exercises.contains(where: \.leveledUp) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.green)
                    }
                }
                Text("\(workout.doneSets) sets · \(durationString(workout.duration)) · \(compact(workout.volume)) \(store.data.settings.unit)")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.faint)
        }
        .foregroundStyle(Theme.ink)
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct WorkoutDetailView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let workout: Workout
    @State private var confirmDelete = false

    var body: some View {
        let unit = store.data.settings.unit
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    StatTile(value: durationString(workout.duration), label: "Time")
                    StatTile(value: "\(workout.doneSets)", label: "Sets")
                    StatTile(value: compact(workout.volume), label: "Volume \(unit)")
                }
                ForEach(workout.exercises) { ex in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 7) {
                            Circle().fill(Theme.red).frame(width: 6, height: 6)
                            Text(ex.name).font(.system(size: 16, weight: .bold))
                            if ex.leveledUp {
                                Text("LEVEL UP")
                                    .font(.system(size: 10, weight: .heavy))
                                    .foregroundStyle(Theme.green)
                            }
                        }
                        ForEach(Array(ex.doneSets.enumerated()), id: \.offset) { i, s in
                            HStack {
                                Text("Set \(i + 1)").foregroundStyle(Theme.muted)
                                Spacer()
                                Text("\(fmt(s.weight)) \(unit) × \(s.reps)")
                                    .fontWeight(.semibold)
                                    .monospacedDigit()
                            }
                            .font(.system(size: 14))
                        }
                    }
                    .card()
                }
                Button(role: .destructive) { confirmDelete = true } label: {
                    Text("Delete workout")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.red)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .padding(.top, 6)
            }
            .padding(20)
        }
        .background(Theme.bg)
        .navigationTitle(workout.routineName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .confirmationDialog("Delete this workout?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                store.deleteWorkout(workout.id)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("It will be removed from your history and streak.")
        }
    }
}
