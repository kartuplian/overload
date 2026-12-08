import Foundation
import SwiftUI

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

@MainActor
final class Store: ObservableObject {
    /// Everything the app knows. Saved to the app's Documents folder on every change.
    @Published var data: AppData { didSet { save() } }
    /// The workout just finished, shown on the summary screen.
    @Published var summary: Workout?

    private static let fileURL: URL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("overload.json")

    init() {
        if let raw = try? Data(contentsOf: Store.fileURL),
           let decoded = try? JSONDecoder.app.decode(AppData.self, from: raw) {
            data = decoded
        } else {
            data = AppData(routines: Seed.routines)
        }
    }

    func save() {
        guard let raw = try? JSONEncoder.app.encode(data) else { return }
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
            // After a level-up the weight went up, so start again at the bottom of the rep range.
            let lastReps = (last?.leveledUp ?? true) ? [] : (last?.doneSets.map(\.reps) ?? [])
            let sets = (0..<max(t.sets, 1)).map { i in
                LoggedSet(weight: t.weight, reps: i < lastReps.count ? lastReps[i] : t.minReps)
            }
            return LoggedExercise(templateID: t.id, name: t.name, minReps: t.minReps, maxReps: t.maxReps,
                                  increment: t.increment, restSeconds: t.restSeconds, sets: sets, lastReps: lastReps)
        }
        data.active = Workout(routineID: routine.id, routineName: routine.name, exercises: exercises)
    }

    func discardActive() {
        data.active = nil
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
        summary = w.doneSets > 0 ? w : nil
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

    func history(for templateID: UUID) -> [WeightPoint] {
        let points: [WeightPoint] = data.workouts.compactMap { w in
            guard let e = w.exercises.first(where: { $0.templateID == templateID }) else { return nil }
            return WeightPoint(date: w.start, weight: e.workingWeight)
        }
        return Array(points.reversed())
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

    // MARK: - Streaks (weekly: hit your weekly goal to keep it alive)

    var calendar: Calendar {
        var c = Calendar(identifier: .iso8601)
        c.timeZone = .current
        return c
    }

    func weekStart(_ date: Date) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? date
    }

    var workoutsThisWeek: Int {
        let s = weekStart(.now)
        return data.workouts.filter { $0.start >= s }.count
    }

    var weekCounts: [Date: Int] {
        var counts: [Date: Int] = [:]
        for w in data.workouts { counts[weekStart(w.start), default: 0] += 1 }
        return counts
    }

    /// Consecutive weeks that met the goal. The current week counts once it's met,
    /// and doesn't break the streak while it's still in progress.
    var streakWeeks: Int {
        let goal = data.settings.weeklyGoal
        let counts = weekCounts
        var week = weekStart(.now)
        var streak = (counts[week] ?? 0) >= goal ? 1 : 0
        while true {
            guard let prev = calendar.date(byAdding: .weekOfYear, value: -1, to: week) else { break }
            week = prev
            if (counts[week] ?? 0) >= goal { streak += 1 } else { break }
        }
        return streak
    }

    var bestStreak: Int {
        let goal = data.settings.weeklyGoal
        let counts = weekCounts
        guard let first = data.workouts.last?.start else { return 0 }
        var week = weekStart(first)
        let now = weekStart(.now)
        var best = 0, run = 0
        while week <= now {
            if (counts[week] ?? 0) >= goal { run += 1; best = max(best, run) } else if week < now { run = 0 }
            guard let next = calendar.date(byAdding: .weekOfYear, value: 1, to: week) else { break }
            week = next
        }
        return best
    }

    // MARK: - Backup

    func backupFileURL() -> URL {
        let stamp = Date.now.formatted(.iso8601.year().month().day())
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Overload-Backup-\(stamp).json")
        if let raw = try? JSONEncoder.app.encode(data) { try? raw.write(to: url, options: .atomic) }
        return url
    }

    func importBackup(from url: URL) throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let raw = try Data(contentsOf: url)
        data = try JSONDecoder.app.decode(AppData.self, from: raw)
    }
}
