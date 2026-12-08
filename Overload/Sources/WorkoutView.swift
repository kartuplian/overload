import SwiftUI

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

    var body: some View {
        let unit = store.data.settings.unit
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(workout.exercises) { $ex in
                        ExerciseCard(exercise: $ex, unit: unit) {
                            timer.start(seconds: ex.restSeconds)
                        }
                    }
                    Button {
                        confirmFinish = true
                    } label: {
                        Text("Finish workout")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .padding(.top, 8)
                }
                .padding()
                .padding(.bottom, 90)
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                if timer.isRunning {
                    RestBar()
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.spring(duration: 0.35), value: timer.isRunning)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { confirmDiscard = true }
                        .foregroundStyle(.secondary)
                }
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 0) {
                        Text(workout.wrappedValue.routineName).font(.headline)
                        Text(workout.wrappedValue.start, style: .timer)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Finish") { confirmFinish = true }.bold()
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
                Text("Sets you didn't check off won't be saved.")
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

struct ExerciseCard: View {
    @Binding var exercise: LoggedExercise
    let unit: String
    let onSetDone: () -> Void

    private var readyToLevel: Bool {
        !exercise.sets.isEmpty && exercise.sets.allSatisfy { $0.done && $0.reps >= exercise.maxReps }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(exercise.name).font(.title3.bold())
                    Text("\(exercise.sets.count) × \(exercise.minReps)–\(exercise.maxReps) reps · rest \(exercise.restSeconds)s")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if readyToLevel {
                    Label("Level up", systemImage: "arrow.up.circle.fill")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .foregroundStyle(.white)
                        .background(Theme.gradient, in: Capsule())
                        .transition(.scale.combined(with: .opacity))
                }
            }

            HStack(spacing: 10) {
                Text("SET").frame(width: 28)
                Text(unit.uppercased()).frame(maxWidth: .infinity)
                Text("REPS").frame(width: 124)
                Color.clear.frame(width: 34, height: 1)
            }
            .font(.caption2.weight(.bold))
            .foregroundStyle(.secondary)

            ForEach($exercise.sets) { $set in
                let number = (exercise.sets.firstIndex(where: { $0.id == set.id }) ?? 0) + 1
                SetRow(number: number, set: $set,
                       last: number - 1 < exercise.lastReps.count ? exercise.lastReps[number - 1] : nil,
                       maxReps: exercise.maxReps, onDone: onSetDone)
            }

            HStack {
                Button {
                    let template = exercise.sets.last ?? LoggedSet(weight: 0, reps: exercise.minReps)
                    exercise.sets.append(LoggedSet(weight: template.weight, reps: template.reps))
                } label: {
                    Label("Set", systemImage: "plus")
                        .font(.subheadline.bold())
                }
                .buttonStyle(.bordered)
                if exercise.sets.count > 1 {
                    Button {
                        exercise.sets.removeLast()
                    } label: {
                        Image(systemName: "minus").font(.subheadline.bold())
                    }
                    .buttonStyle(.bordered)
                }
                Spacer()
                Text("\(exercise.maxReps) reps on every set → +\(fmt(exercise.increment)) \(unit)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.trailing)
            }
        }
        .card()
        .animation(.spring(duration: 0.3), value: readyToLevel)
    }
}

struct SetRow: View {
    let number: Int
    @Binding var set: LoggedSet
    let last: Int?
    let maxReps: Int
    let onDone: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text("\(number)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 28)

            TextField("0", value: $set.weight, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .font(.title3.bold().monospacedDigit())
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity)
                .background(Theme.field, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            HStack(spacing: 0) {
                Button { if set.reps > 0 { set.reps -= 1 } } label: {
                    Image(systemName: "minus").frame(width: 34, height: 42)
                }
                VStack(spacing: 0) {
                    Text("\(set.reps)")
                        .font(.title3.bold().monospacedDigit())
                        .foregroundStyle(set.reps >= maxReps ? Theme.accent : .primary)
                        .contentTransition(.numericText())
                    if let last {
                        Text("last \(last)")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 52)
                Button { set.reps += 1 } label: {
                    Image(systemName: "plus").frame(width: 34, height: 42)
                }
            }
            .font(.subheadline.bold())
            .foregroundStyle(.primary)
            .background(Theme.field, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .frame(width: 124)
            .animation(.snappy, value: set.reps)

            Button {
                hideKeyboard()
                set.done.toggle()
                if set.done {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    onDone()
                }
            } label: {
                Image(systemName: set.done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 30))
                    .foregroundStyle(set.done ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Color.secondary))
                    .symbolEffect(.bounce, value: set.done)
            }
            .frame(width: 34)
        }
        .buttonStyle(.plain)
        .opacity(set.done ? 0.75 : 1)
    }
}

struct RestBar: View {
    @EnvironmentObject var timer: RestTimer

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.2)) { context in
            let remaining = max(0, (timer.endDate ?? context.date).timeIntervalSince(context.date))
            let progress = timer.total > 0 ? remaining / timer.total : 0
            HStack(spacing: 12) {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.12), lineWidth: 5)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(Theme.gradient, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: "timer").font(.caption.bold())
                }
                .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 0) {
                    Text("Rest").font(.caption).foregroundStyle(.secondary)
                    Text(clock(remaining))
                        .font(.title2.bold().monospacedDigit())
                }
                Spacer()
                Button("−15") { timer.add(-15) }.buttonStyle(.bordered)
                Button("+15") { timer.add(15) }.buttonStyle(.bordered)
                Button { timer.stop() } label: {
                    Image(systemName: "forward.end.fill")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal)
            .padding(.bottom, 6)
        }
    }

    private func clock(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.up))
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}
