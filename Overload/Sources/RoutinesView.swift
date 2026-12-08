import SwiftUI

struct RoutinesView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach($store.data.routines) { $routine in
                        NavigationLink {
                            RoutineEditor(routine: $routine)
                        } label: {
                            Label {
                                VStack(alignment: .leading) {
                                    Text(routine.name).font(.headline)
                                    Text("\(routine.exercises.count) exercises")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            } icon: {
                                Image(systemName: routine.symbol).foregroundStyle(Theme.accent)
                            }
                        }
                    }
                    .onDelete { store.data.routines.remove(atOffsets: $0) }
                    .onMove { store.data.routines.move(fromOffsets: $0, toOffset: $1) }
                } footer: {
                    Text("The app suggests these in order, so the next one up is always the one after your last workout.")
                }
            }
            .navigationTitle("Routines")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        store.data.routines.append(Routine(name: "New routine"))
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
    }
}

struct RoutineEditor: View {
    @EnvironmentObject var store: Store
    @Binding var routine: Routine

    private let symbols = ["dumbbell.fill", "figure.strengthtraining.traditional", "figure.rower",
                           "figure.step.training", "figure.core.training", "figure.run",
                           "figure.cross.training", "bolt.fill", "flame.fill"]

    var body: some View {
        Form {
            Section("Name") {
                TextField("Routine name", text: $routine.name)
            }
            Section("Icon") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(symbols, id: \.self) { s in
                            Button { routine.symbol = s } label: {
                                Image(systemName: s)
                                    .font(.title3)
                                    .frame(width: 46, height: 46)
                                    .foregroundStyle(routine.symbol == s ? .white : .secondary)
                                    .background(routine.symbol == s ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.field),
                                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            Section {
                ForEach($routine.exercises) { $ex in
                    NavigationLink {
                        ExerciseEditor(exercise: $ex)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ex.name)
                            Text("\(ex.sets) × \(ex.minReps)–\(ex.maxReps) @ \(fmt(ex.weight)) \(store.data.settings.unit)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete { routine.exercises.remove(atOffsets: $0) }
                .onMove { routine.exercises.move(fromOffsets: $0, toOffset: $1) }

                Button {
                    routine.exercises.append(ExerciseTemplate(name: "New exercise"))
                } label: {
                    Label("Add exercise", systemImage: "plus.circle.fill")
                }
            } header: {
                Text("Exercises")
            } footer: {
                Text("Swipe left to delete. Tap Edit to reorder.")
            }
        }
        .navigationTitle(routine.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
    }
}

struct ExerciseEditor: View {
    @EnvironmentObject var store: Store
    @Binding var exercise: ExerciseTemplate

    var body: some View {
        let unit = store.data.settings.unit
        Form {
            Section("Exercise") {
                TextField("Name", text: $exercise.name)
            }
            Section {
                Stepper("Sets: \(exercise.sets)", value: $exercise.sets, in: 1...10)
                Stepper("Min reps: \(exercise.minReps)", value: $exercise.minReps, in: 1...50)
                    .onChange(of: exercise.minReps) { _, v in
                        if exercise.maxReps < v { exercise.maxReps = v }
                    }
                Stepper("Max reps: \(exercise.maxReps)", value: $exercise.maxReps, in: 1...50)
                    .onChange(of: exercise.maxReps) { _, v in
                        if exercise.minReps > v { exercise.minReps = v }
                    }
            } header: {
                Text("Target")
            } footer: {
                Text("Hit the max reps on every set and the weight goes up automatically next time. Then you build back up from the min reps.")
            }
            Section("Weight") {
                HStack {
                    Text("Next working weight")
                    Spacer()
                    TextField("0", value: $exercise.weight, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                    Text(unit).foregroundStyle(.secondary)
                }
                Picker("Increase by", selection: $exercise.increment) {
                    ForEach([0.5, 1, 1.25, 2, 2.5, 5, 10], id: \.self) { v in
                        Text("\(fmt(v)) \(unit)").tag(v)
                    }
                }
            }
            Section("Rest timer") {
                Stepper("\(exercise.restSeconds / 60):\(String(format: "%02d", exercise.restSeconds % 60)) min",
                        value: $exercise.restSeconds, in: 15...600, step: 15)
            }
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { hideKeyboard() }.bold()
            }
        }
    }
}
