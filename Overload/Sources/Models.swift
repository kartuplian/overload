import Foundation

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
}

struct Routine: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String = "dumbbell.fill"
    var exercises: [ExerciseTemplate] = []
}

struct LoggedSet: Codable, Identifiable, Hashable {
    var id = UUID()
    var weight: Double
    var reps: Int
    var done: Bool = false

    /// Estimated one-rep max (Epley).
    var e1rm: Double { reps <= 1 ? weight : weight * (1 + Double(reps) / 30) }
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
    /// Reps from the previous session, shown as a "beat this" hint.
    var lastReps: [Int] = []

    var doneSets: [LoggedSet] { sets.filter(\.done) }
    var workingWeight: Double { doneSets.map(\.weight).max() ?? 0 }
    var bestE1RM: Double { doneSets.map(\.e1rm).max() ?? 0 }
}

struct Workout: Codable, Identifiable, Hashable {
    var id = UUID()
    var routineID: UUID
    var routineName: String
    var start: Date = .now
    var end: Date?
    var exercises: [LoggedExercise]

    var doneSets: Int { exercises.reduce(0) { $0 + $1.doneSets.count } }
    var volume: Double {
        exercises.flatMap(\.doneSets).reduce(0) { $0 + $1.weight * Double($1.reps) }
    }
    var duration: TimeInterval { (end ?? .now).timeIntervalSince(start) }
}

struct WeightPoint: Identifiable {
    var id: Date { date }
    let date: Date
    let weight: Double
}

struct Settings: Codable, Hashable {
    var weeklyGoal: Int = 3
    var unit: String = "kg"
}

struct AppData: Codable {
    var routines: [Routine] = []
    /// Finished workouts, newest first.
    var workouts: [Workout] = []
    /// The workout in progress, kept on disk so closing the app never loses it.
    var active: Workout?
    var settings = Settings()
}

enum Seed {
    static func ex(_ name: String, _ sets: Int, _ minR: Int, _ maxR: Int, inc: Double = 2.5, rest: Int = 120) -> ExerciseTemplate {
        ExerciseTemplate(name: name, sets: sets, minReps: minR, maxReps: maxR, weight: 0, increment: inc, restSeconds: rest)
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
