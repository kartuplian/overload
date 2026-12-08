import Foundation
import SwiftUI

// Every model decodes field by field with a fallback, so an app update that adds
// a new field (or an older backup that lacks one) never fails to load your data.
extension KeyedDecodingContainer {
    func value<T: Decodable>(_ key: Key, _ fallback: @autoclosure () -> T) -> T {
        (try? decodeIfPresent(T.self, forKey: key)) ?? fallback()
    }
}

/// An exercise inside a routine. `weight` is the working weight for the next session;
/// the app raises it automatically when you hit the top of the rep range on every set.
struct ExerciseTemplate: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var sets: Int = 3
    var minReps: Int = 8
    var maxReps: Int = 12
    var weight: Double = 0
    var increment: Double = 2.5
    var restSeconds: Int = 120

    enum CodingKeys: String, CodingKey { case id, name, sets, minReps, maxReps, weight, increment, restSeconds }
}

extension ExerciseTemplate {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        name = c.value(.name, "Exercise")
        sets = c.value(.sets, 3)
        minReps = c.value(.minReps, 8)
        maxReps = c.value(.maxReps, 12)
        weight = c.value(.weight, 0.0)
        increment = c.value(.increment, 2.5)
        restSeconds = c.value(.restSeconds, 120)
    }
}

struct Routine: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String = "dumbbell.fill"
    var exercises: [ExerciseTemplate] = []

    enum CodingKeys: String, CodingKey { case id, name, symbol, exercises }
}

extension Routine {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        name = c.value(.name, "Routine")
        symbol = c.value(.symbol, "dumbbell.fill")
        exercises = c.value(.exercises, [ExerciseTemplate]())
    }
}

struct LoggedSet: Codable, Identifiable, Hashable {
    var id = UUID()
    var weight: Double
    var reps: Int
    var done: Bool = false

    /// Estimated one-rep max (Epley).
    var e1rm: Double { reps <= 1 ? weight : weight * (1 + Double(reps) / 30) }

    enum CodingKeys: String, CodingKey { case id, weight, reps, done }
}

extension LoggedSet {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        weight = c.value(.weight, 0.0)
        reps = c.value(.reps, 0)
        done = c.value(.done, false)
    }
}

struct LoggedExercise: Codable, Identifiable, Hashable {
    var id = UUID()
    var templateID: UUID
    var name: String
    var minReps: Int
    var maxReps: Int
    var increment: Double
    var restSeconds: Int
    var sets: [LoggedSet]
    var leveledUp: Bool = false
    /// Reps and weight from the previous session, shown as a "beat this" hint.
    var lastReps: [Int] = []
    var lastWeight: Double = 0

    var doneSets: [LoggedSet] { sets.filter(\.done) }
    var workingWeight: Double { doneSets.map(\.weight).max() ?? 0 }
    var bestE1RM: Double { doneSets.map(\.e1rm).max() ?? 0 }
    var volume: Double { doneSets.reduce(0) { $0 + $1.weight * Double($1.reps) } }

    enum CodingKeys: String, CodingKey {
        case id, templateID, name, minReps, maxReps, increment, restSeconds, sets, leveledUp, lastReps, lastWeight
    }
}

extension LoggedExercise {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        templateID = c.value(.templateID, UUID())
        name = c.value(.name, "Exercise")
        minReps = c.value(.minReps, 8)
        maxReps = c.value(.maxReps, 12)
        increment = c.value(.increment, 2.5)
        restSeconds = c.value(.restSeconds, 120)
        sets = c.value(.sets, [LoggedSet]())
        leveledUp = c.value(.leveledUp, false)
        lastReps = c.value(.lastReps, [Int]())
        lastWeight = c.value(.lastWeight, 0.0)
    }
}

struct Workout: Codable, Identifiable, Hashable {
    var id = UUID()
    var routineID: UUID
    var routineName: String
    var start: Date = .now
    var end: Date?
    var exercises: [LoggedExercise]

    var doneSets: Int { exercises.reduce(0) { $0 + $1.doneSets.count } }
    var totalSets: Int { exercises.reduce(0) { $0 + $1.sets.count } }
    var volume: Double { exercises.reduce(0) { $0 + $1.volume } }
    var duration: TimeInterval { (end ?? .now).timeIntervalSince(start) }

    enum CodingKeys: String, CodingKey { case id, routineID, routineName, start, end, exercises }
}

extension Workout {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        routineID = c.value(.routineID, UUID())
        routineName = c.value(.routineName, "Workout")
        start = c.value(.start, Date.now)
        end = try? c.decodeIfPresent(Date.self, forKey: .end)
        exercises = c.value(.exercises, [LoggedExercise]())
    }
}

enum Appearance: String, Codable, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

struct AppSettings: Codable, Hashable {
    /// Training days per week. 7 minus this is how many rest days a week the streak allows.
    var weeklyGoal: Int = 6
    var unit: String = "kg"
    var appearance: Appearance = .system
    var name: String = ""

    enum CodingKeys: String, CodingKey { case weeklyGoal, unit, appearance, name }
}

extension AppSettings {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        weeklyGoal = c.value(.weeklyGoal, 6)
        unit = c.value(.unit, "kg")
        appearance = c.value(.appearance, Appearance.system)
        name = c.value(.name, "")
    }
}

struct AppData: Codable {
    var routines: [Routine] = []
    /// Finished workouts, newest first.
    var workouts: [Workout] = []
    /// The workout in progress, kept on disk so closing the app never loses it.
    var active: Workout?
    var settings = AppSettings()

    enum CodingKeys: String, CodingKey { case routines, workouts, active, settings }
}

extension AppData {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        routines = c.value(.routines, [Routine]())
        workouts = c.value(.workouts, [Workout]())
        active = try? c.decodeIfPresent(Workout.self, forKey: .active)
        settings = c.value(.settings, AppSettings())
    }
}

// MARK: - Chart helpers

struct ChartPoint: Identifiable {
    let date: Date
    let value: Double
    var id: Date { date }
}

struct WeekBar: Identifiable {
    let week: Date
    let count: Int
    var id: Date { week }
}

enum Metric: String, CaseIterable, Identifiable {
    case e1rm, weight, volume, reps
    var id: String { rawValue }
    var title: String {
        switch self {
        case .e1rm: return "1RM"
        case .weight: return "Weight"
        case .volume: return "Volume"
        case .reps: return "Reps"
        }
    }
}

enum TimeRange: String, CaseIterable, Identifiable {
    case month = "1M", quarter = "3M", half = "6M", year = "1Y", all = "All"
    var id: String { rawValue }
    var start: Date? {
        let cal = Calendar.current
        switch self {
        case .month: return cal.date(byAdding: .month, value: -1, to: .now)
        case .quarter: return cal.date(byAdding: .month, value: -3, to: .now)
        case .half: return cal.date(byAdding: .month, value: -6, to: .now)
        case .year: return cal.date(byAdding: .year, value: -1, to: .now)
        case .all: return nil
        }
    }
}

// MARK: - Starting routines (your back/bi, chest/tri, legs split)

enum Seed {
    static func ex(_ name: String, _ sets: Int, _ minR: Int, _ maxR: Int,
                   inc: Double = 2.5, rest: Int = 120) -> ExerciseTemplate {
        ExerciseTemplate(name: name, sets: sets, minReps: minR, maxReps: maxR,
                         weight: 0, increment: inc, restSeconds: rest)
    }

    static let routines: [Routine] = [
        Routine(name: "Back & Biceps", symbol: "figure.rower", exercises: [
            ex("Lat Pulldown", 3, 8, 12),
            ex("Seated Cable Row", 3, 8, 12),
            ex("One-Arm Dumbbell Row", 3, 8, 12, inc: 2),
            ex("Barbell Curl", 3, 8, 12, rest: 90),
            ex("Hammer Curl", 3, 10, 15, inc: 2, rest: 90),
        ]),
        Routine(name: "Chest & Triceps", symbol: "figure.strengthtraining.traditional", exercises: [
            ex("Bench Press", 3, 6, 10, rest: 150),
            ex("Incline Dumbbell Press", 3, 8, 12, inc: 2),
            ex("Cable Fly", 3, 10, 15, rest: 90),
            ex("Triceps Pushdown", 3, 10, 15, rest: 90),
            ex("Overhead Triceps Extension", 3, 10, 15, rest: 90),
        ]),
        Routine(name: "Legs", symbol: "figure.step.training", exercises: [
            ex("Squat", 3, 6, 10, rest: 180),
            ex("Romanian Deadlift", 3, 8, 12, rest: 150),
            ex("Leg Press", 3, 10, 15, inc: 5),
            ex("Leg Curl", 3, 10, 15, rest: 90),
            ex("Calf Raise", 3, 12, 20, inc: 5, rest: 60),
        ]),
    ]
}
