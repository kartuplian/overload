import SwiftUI
import UIKit

/// Black top panel with a big clock (workout time, or the rest countdown),
/// and a white sheet with your exercises underneath.
struct WorkoutView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var timer: RestTimer
    @State private var confirmFinish = false
    @State private var confirmDiscard = false

    private var workout: Binding<Workout> {
        Binding(
            get: { store.data.active ?? Workout(routineID: UUID(), routineName: "", exercises: []) },
            set: { if store.data.active != nil { store.data.active = $0 } }
        )
    }

    private let sheetShape = UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)

    var body: some View {
        let w = workout.wrappedValue
        let unit = store.data.settings.unit
        NavigationStack {
            VStack(spacing: 0) {
                TimerPanel(workout: w)
                ZStack(alignment: .top) {
                    sheetShape
                        .fill(Theme.sheet)
                        .ignoresSafeArea(edges: .bottom)
                    ScrollView {
                        VStack(spacing: 14) {
                            ForEach(workout.exercises) { $ex in
                                ExerciseCard(exercise: $ex, unit: unit) {
                                    let allDone = store.data.active?.exercises.allSatisfy { $0.sets.allSatisfy(\.done) } ?? false
                                    if allDone { timer.stop() } else { timer.start(seconds: ex.restSeconds) }
                                }
                            }
                            PrimaryButton(title: "Finish workout", icon: "checkmark") { confirmFinish = true }
                                .padding(.top, 6)
                        }
                        .padding(16)
                        .padding(.top, 6)
                        .padding(.bottom, 30)
                    }
                    .scrollIndicators(.hidden)
                    .scrollDismissesKeyboard(.interactively)
                    .clipShape(sheetShape)
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.black, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { confirmDiscard = true } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(Color.white.opacity(0.14), in: Circle())
                    }
                }
                ToolbarItem(placement: .principal) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text("\(w.doneSets)")
                            .font(.system(size: 17, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text("/ \(w.totalSets) sets")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { confirmFinish = true } label: {
                        Text("Finish")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 14)
                            .frame(height: 32)
                            .background(Color.white, in: Capsule())
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { hideKeyboard() }.bold()
                }
            }
            .confirmationDialog("Finish this workout?", isPresented: $confirmFinish, titleVisibility: .visible) {
                Button("Finish workout") {
                    hideKeyboard()
                    timer.stop()
                    store.finishActive()
                }
                Button("Keep going", role: .cancel) {}
            } message: {
                Text("Sets you didn't tick off won't be saved.")
            }
            .confirmationDialog("Discard this workout?", isPresented: $confirmDiscard, titleVisibility: .visible) {
                Button("Discard workout", role: .destructive) {
                    timer.stop()
                    store.discardActive()
                }
                Button("Keep going", role: .cancel) {}
            } message: {
                Text("Nothing from this session will be saved.")
            }
        }
    }
}

struct TimerPanel: View {
    @EnvironmentObject var timer: RestTimer
    let workout: Workout

    var body: some View {
        VStack(spacing: 0) {
            if timer.isRunning {
                RestCountdown()
                    .transition(.opacity)
            } else {
                VStack(spacing: 6) {
                    Text(workout.start, style: .timer)
                        .font(.system(size: 60, weight: .bold))
                        .monospacedDigit()
                    Text(workout.routineName.uppercased())
                        .font(.system(size: 12, weight: .semibold))
                        .tracking(1.4)
                        .foregroundStyle(.white.opacity(0.45))
                }
                .padding(.top, 8)
                .padding(.bottom, 26)
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .foregroundStyle(.white)
        .animation(.spring(duration: 0.4), value: timer.isRunning)
    }
}

struct RestCountdown: View {
    @EnvironmentObject var timer: RestTimer

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
            let remaining = max(0, (timer.endDate ?? context.date).timeIntervalSince(context.date))
            let progress = timer.total > 0 ? remaining / timer.total : 0
            VStack(spacing: 14) {
                Text(clock(remaining))
                    .font(.system(size: 84, weight: .bold))
                    .monospacedDigit()
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.15))
                        Capsule().fill(Color.white).frame(width: geo.size.width * progress)
                    }
                }
                .frame(width: 150, height: 4)
                HStack(spacing: 40) {
                    Button { timer.add(-15) } label: {
                        Image(systemName: "gobackward.15").font(.system(size: 22, weight: .medium))
                    }
                    Button { timer.stop() } label: {
                        Text("Skip")
                            .font(.system(size: 16, weight: .semibold))
                            .padding(.horizontal, 24)
                            .frame(height: 40)
                            .background(Color.white.opacity(0.14), in: Capsule())
                    }
                    Button { timer.add(15) } label: {
                        Image(systemName: "goforward.15").font(.system(size: 22, weight: .medium))
                    }
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
            .padding(.bottom, 22)
        }
    }
}

struct ExerciseCard: View {
    @Binding var exercise: LoggedExercise
    let unit: String
    let onSetDone: () -> Void

    private var earned: Bool {
        !exercise.sets.isEmpty && exercise.sets.allSatisfy { $0.done && $0.reps >= exercise.maxReps }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 7) {
                        Circle().fill(Theme.red).frame(width: 6, height: 6)
                        Text(exercise.name)
                            .font(.system(size: 18, weight: .bold))
                    }
                    Text("\(exercise.sets.count) × \(exercise.minReps)–\(exercise.maxReps) reps · rest \(clock(Double(exercise.restSeconds)))")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                Menu {
                    Button { addSet() } label: { Label("Add set", systemImage: "plus") }
                    if exercise.sets.count > 1 {
                        Button(role: .destructive) { exercise.sets.removeLast() } label: {
                            Label("Remove last set", systemImage: "minus")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.muted)
                        .frame(width: 34, height: 28)
                        .contentShape(Rectangle())
                }
            }

            if !exercise.lastReps.isEmpty {
                Text("Last time  \(fmt(exercise.lastWeight)) \(unit) × \(exercise.lastReps.map(String.init).joined(separator: " · "))")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.muted)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.field.opacity(0.7), in: Capsule())
            }

            VStack(spacing: 8) {
                ForEach(exercise.sets) { set in
                    SetRow(number: index(of: set.id) + 1, set: binding(for: set.id),
                           unit: unit, maxReps: exercise.maxReps, onDone: onSetDone)
                }
            }

            HStack(spacing: 6) {
                Image(systemName: earned ? "arrow.up.circle.fill" : "arrow.up.circle")
                Text(earned
                     ? "+\(fmt(exercise.increment)) \(unit) next time"
                     : "\(exercise.maxReps) reps on every set → +\(fmt(exercise.increment)) \(unit) next time")
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(earned ? Theme.green : Theme.faint)
            .padding(.top, 2)
        }
        .padding(16)
        .background(Theme.sheetCard, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .animation(.spring(duration: 0.3), value: earned)
    }

    private func index(of id: UUID) -> Int {
        exercise.sets.firstIndex { $0.id == id } ?? 0
    }

    private func addSet() {
        let last = exercise.sets.last ?? LoggedSet(weight: exercise.lastWeight, reps: exercise.minReps)
        exercise.sets.append(LoggedSet(weight: last.weight, reps: last.reps))
    }

    /// Editing a set's weight also updates the later sets that still had the old weight.
    private func binding(for id: UUID) -> Binding<LoggedSet> {
        Binding(
            get: { exercise.sets.first { $0.id == id } ?? LoggedSet(weight: 0, reps: 0) },
            set: { new in
                var sets = exercise.sets
                guard let i = sets.firstIndex(where: { $0.id == id }) else { return }
                let oldWeight = sets[i].weight
                sets[i] = new
                if new.weight != oldWeight {
                    for j in sets.indices where j > i && !sets[j].done && sets[j].weight == oldWeight {
                        sets[j].weight = new.weight
                    }
                }
                exercise.sets = sets
            }
        )
    }
}

struct SetRow: View {
    let number: Int
    @Binding var set: LoggedSet
    let unit: String
    let maxReps: Int
    let onDone: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text("\(number)")
                .font(.system(size: 15, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.faint)
                .frame(width: 16)

            HStack(spacing: 4) {
                WeightField(value: $set.weight)
                    .font(.system(size: 19, weight: .bold).monospacedDigit())
                    .multilineTextAlignment(.trailing)
                Text(unit)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 12)
            .frame(height: 46)
            .frame(maxWidth: .infinity)
            .background(Theme.field, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .opacity(set.done ? 0.55 : 1)

            HStack(spacing: 0) {
                stepButton("minus") { if set.reps > 0 { set.reps -= 1 } }
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(set.reps)")
                        .font(.system(size: 19, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(set.reps >= maxReps ? Theme.green : Theme.ink)
                        .contentTransition(.numericText())
                    Text("reps")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.muted)
                }
                .frame(minWidth: 56)
                stepButton("plus") { set.reps += 1 }
            }
            .frame(height: 46)
            .background(Theme.field, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .opacity(set.done ? 0.55 : 1)
            .animation(.snappy, value: set.reps)

            Button {
                hideKeyboard()
                withAnimation(.spring(duration: 0.25)) { set.done.toggle() }
                if set.done {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    onDone()
                }
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(set.done ? Theme.ink : Color.clear)
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(set.done ? Theme.ink : Theme.faint, lineWidth: 1.5)
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(Theme.bg)
                        .opacity(set.done ? 1 : 0)
                }
                .frame(width: 30, height: 30)
                .frame(width: 38, height: 46)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func stepButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.muted)
                .frame(width: 32, height: 46)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
