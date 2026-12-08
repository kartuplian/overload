import Foundation
import SwiftUI
import UIKit

extension JSONEncoder {
    static var app: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }
}

extension JSONDecoder {
    static var app: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
}

struct StreakInfo {
    /// Days in the current streak (rest days inside it count too).
    var current = 0
    var best = 0
    /// Rest days per week that don't break the streak (7 minus your training days).
    var restAllowance = 1
    var restLeftThisWeek = 1
    var trainedToday = false
    var daysThisWeek = 0
    /// No rest days left this week and nothing logged today: train or lose it.
    var atRisk: Bool { current > 0 && !trainedToday && restLeftThisWeek == 0 }
}

@MainActor
final class Store: ObservableObject {
    /// Everything the app knows. Saved to the app's Documents folder shortly after every change.
    @Published var data: AppData { didSet { scheduleSave() } }
    /// The workout just finished, shown on the summary screen.
    @Published var summary: Workout?
    private var saveTask: Task<Void, Never>?

    let calendar: Calendar = {
        var c = Calendar(identifier: .iso8601) // weeks start on Monday
        c.timeZone = .current
        c.locale = .current
        return c
    }()

    private static let fileURL: URL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("overload.json")

    init() {
        let url = Store.fileURL
        if let raw = try? Data(contentsOf: url) {
            if let decoded = try? JSONDecoder.app.decode(AppData.self, from: raw) {
                data = decoded
                return
            }
            // Never overwrite a file we couldn't read: move it aside so it can be recovered.
            let aside = url.deletingLastPathComponent()
                .appendingPathComponent("overload-unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: url, to: aside)
        }
        data = AppData(routines: Seed.routines)
    }

    /// Typing a weight changes data on every keystroke, so writes are batched:
    /// the file is written 0.4 s after the last change (and right away when the app goes to the background).
    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    func saveNow() {
        saveTask?.cancel()
        saveTask = nil
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let raw = try? encoder.encode(data) else { return }
        try? raw.write(to: Store.fileURL, options: .atomic)
    }

    // MARK: - Workouts

    func lastLog(for templateID: UUID) -> LoggedExercise? {
        for w in data.workouts {
            if let e = w.exercises.first(where: { $0.templateID == templateID && !$0.doneSets.isEmpty }) {
                return e
            }
        }
        return nil
    }

    func start(_ routine: Routine) {
        guard data.active == nil else { return }
        let exercises = routine.exercises.map { t -> LoggedExercise in
            let last = lastLog(for: t.id)
            let lastDone = last?.doneSets ?? []
            // After a level-up the weight went up, so start again at the bottom of the rep range.
            let carryReps: [Int] = (last?.leveledUp == false) ? lastDone.map(\.reps) : []
            let sets = (0..<max(t.sets, 1)).map { i in
                LoggedSet(weight: t.weight, reps: i < carryReps.count ? carryReps[i] : t.minReps)
            }
            return LoggedExercise(templateID: t.id, name: t.name, minReps: t.minReps, maxReps: t.maxReps,
                                  increment: t.increment, restSeconds: t.restSeconds, sets: sets,
                                  lastReps: lastDone.map(\.reps), lastWeight: last?.workingWeight ?? 0)
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        data.active = Workout(routineID: routine.id, routineName: routine.name, exercises: exercises)
        saveNow()
    }

    func discardActive() {
        data.active = nil
        saveNow()
    }

    /// Finishes the active workout and applies progressive overload:
    /// every set done at the working weight with reps at the top of the range → next time weight + increment.
    func finishActive() {
        guard var w = data.active else { return }
        var d = data
        w.end = .now
        w.exercises.removeAll { $0.doneSets.isEmpty }
        for i in w.exercises.indices {
            let ex = w.exercises[i]
            let working = ex.workingWeight
            let allDone = ex.doneSets.count == ex.sets.count
            let hitTop = ex.doneSets.allSatisfy { $0.reps >= ex.maxReps && $0.weight >= working }
            var next = working
            if allDone && hitTop && working > 0 {
                next = working + ex.increment
                w.exercises[i].leveledUp = true
            }
            if let idx = templateIndex(ex.templateID) {
                d.routines[idx.0].exercises[idx.1].weight = next
            }
        }
        d.active = nil
        if w.doneSets > 0 { d.workouts.insert(w, at: 0) }
        data = d
        saveNow()
        summary = w.doneSets > 0 ? w : nil
    }

    func deleteWorkout(_ id: UUID) {
        data.workouts.removeAll { $0.id == id }
        saveNow()
    }

    func templateIndex(_ id: UUID) -> (Int, Int)? {
        for (r, routine) in data.routines.enumerated() {
            if let e = routine.exercises.firstIndex(where: { $0.id == id }) { return (r, e) }
        }
        return nil
    }

    /// True if this exercise's best estimated 1RM beats every earlier workout.
    func isPR(_ ex: LoggedExercise, in workout: Workout) -> Bool {
        let best = ex.bestE1RM
        guard best > 0 else { return false }
        let earlier = data.workouts
            .filter { $0.id != workout.id && $0.start < workout.start }
            .flatMap(\.exercises)
            .filter { $0.templateID == ex.templateID }
        guard !earlier.isEmpty else { return false }
        return best > (earlier.map(\.bestE1RM).max() ?? 0)
    }

    // MARK: - Routines

    var nextRoutine: Routine? {
        guard !data.routines.isEmpty else { return nil }
        guard let last = data.workouts.first,
              let i = data.routines.firstIndex(where: { $0.id == last.routineID }) else {
            return data.routines.first
        }
        return data.routines[(i + 1) % data.routines.count]
    }

    func number(of routine: Routine) -> String {
        let i = (data.routines.firstIndex(where: { $0.id == routine.id }) ?? 0) + 1
        return String(format: "%02d", i)
    }

    /// Average of your last sessions of this routine, or a guess from sets and rest times.
    func estimatedMinutes(_ routine: Routine) -> Int {
        let past = data.workouts.filter { $0.routineID == routine.id && $0.end != nil }.prefix(5)
        if !past.isEmpty {
            let avg = past.map(\.duration).reduce(0, +) / Double(past.count)
            return max(5, Int((avg / 60).rounded()))
        }
        let secs = routine.exercises.reduce(0) { $0 + $1.sets * (40 + $1.restSeconds) }
        return max(5, Int((Double(secs) / 60).rounded()))
    }

    var allTemplates: [ExerciseTemplate] { data.routines.flatMap(\.exercises) }

    // MARK: - Days, weeks and the streak

    func day(_ date: Date) -> Date { calendar.startOfDay(for: date) }

    func weekStart(_ date: Date) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? day(date)
    }

    var workoutDays: Set<Date> { Set(data.workouts.map { day($0.start) }) }

    var currentWeekDays: [Date] {
        let s = weekStart(.now)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: s) }
    }

    func dayCount(from a: Date, to b: Date) -> Int {
        (calendar.dateComponents([.day], from: a, to: b).day ?? 0) + 1
    }

    /// Day streak: every day you train extends it, and each week you get
    /// (7 − training days) rest days that don't break it.
    var streak: StreakInfo {
        let days = workoutDays
        let today = day(.now)
        let allowance = max(0, 7 - data.settings.weeklyGoal)
        let thisWeek = weekStart(today)
        var info = StreakInfo()
        info.restAllowance = allowance
        info.restLeftThisWeek = allowance
        info.daysThisWeek = days.filter { $0 >= thisWeek }.count
        guard let first = days.min() else { return info }
        info.trainedToday = days.contains(today)
        // Today only counts once you've trained; until then it can't break anything.
        let lastDay = info.trainedToday ? today : (calendar.date(byAdding: .day, value: -1, to: today) ?? today)

        var best = 0
        var chainStart: Date?
        var restUsed: [Date: Int] = [:]
        var d = first
        while d <= lastDay {
            if days.contains(d) {
                if chainStart == nil {
                    chainStart = d
                    restUsed = [:]
                }
            } else if chainStart != nil {
                let wk = weekStart(d)
                if restUsed[wk, default: 0] < allowance {
                    restUsed[wk, default: 0] += 1
                } else {
                    chainStart = nil
                    restUsed = [:]
                }
            }
            if let s = chainStart { best = max(best, dayCount(from: s, to: d)) }
            guard let next = calendar.date(byAdding: .day, value: 1, to: d) else { break }
            d = next
        }
        info.current = chainStart.map { dayCount(from: $0, to: lastDay) } ?? 0
        info.best = max(best, info.current)
        info.restLeftThisWeek = max(0, allowance - restUsed[thisWeek, default: 0])
        return info
    }

    // MARK: - Stats for the Progress tab

    func workouts(in range: TimeRange) -> [Workout] {
        guard let s = range.start else { return data.workouts }
        return data.workouts.filter { $0.start >= s }
    }

    /// Training days per week (several workouts on one day count once).
    func weekBars(in range: TimeRange) -> [WeekBar] {
        var counts: [Date: Int] = [:]
        for d in workoutDays { counts[weekStart(d), default: 0] += 1 }
        let end = weekStart(.now)
        let from = range.start ?? data.workouts.last?.start ?? .now
        var w = weekStart(from)
        if let floor = calendar.date(byAdding: .weekOfYear, value: -104, to: end), w < floor { w = floor }
        var bars: [WeekBar] = []
        while w <= end {
            bars.append(WeekBar(week: w, count: counts[w] ?? 0))
            guard let next = calendar.date(byAdding: .weekOfYear, value: 1, to: w) else { break }
            w = next
        }
        return bars
    }

    func points(for templateID: UUID, metric: Metric, range: TimeRange) -> [ChartPoint] {
        let since = range.start
        return data.workouts.reversed().compactMap { w -> ChartPoint? in
            if let since, w.start < since { return nil }
            guard let e = w.exercises.first(where: { $0.templateID == templateID }), !e.doneSets.isEmpty else { return nil }
            let v: Double
            switch metric {
            case .e1rm: v = e.bestE1RM
            case .weight: v = e.workingWeight
            case .volume: v = e.volume
            case .reps: v = Double(e.doneSets.reduce(0) { $0 + $1.reps })
            }
            return ChartPoint(date: w.start, value: v)
        }
    }

    // MARK: - Backup

    func importBackup(from url: URL) throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let raw = try Data(contentsOf: url)
        data = try JSONDecoder.app.decode(AppData.self, from: raw)
        saveNow()
    }
}
