import SwiftUI

struct RoutinesView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        NavigationStack {
            List {
                ForEach($store.data.routines) { $routine in
                    ZStack {
                        NavigationLink {
                            RoutineEditor(routine: $routine)
                        } label: {
                            EmptyView()
                        }
                        .opacity(0)
                        RoutineListCard(routine: routine, number: store.number(of: routine))
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 5, leading: 20, bottom: 5, trailing: 20))
                }
                .onDelete { store.data.routines.remove(atOffsets: $0) }
                .onMove { store.data.routines.move(fromOffsets: $0, toOffset: $1) }

                Button {
                    store.data.routines.append(Routine(name: "New routine"))
                } label: {
                    Label("New routine", systemImage: "plus")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(Theme.ghost, style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                        )
                }
                .buttonStyle(.plain)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 5, leading: 20, bottom: 5, trailing: 20))

                Text("Overload suggests your routines in this order, so the next one is always the one after your last workout. Swipe left to delete, or tap Edit to reorder.")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 10, leading: 24, bottom: 20, trailing: 24))
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Theme.bg)
            .navigationTitle("Routines")
            .toolbar { EditButton() }
        }
    }
}

struct RoutineListCard: View {
    let routine: Routine
    let number: String

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Image(systemName: routine.symbol)
                        .font(.system(size: 14, weight: .semibold))
                    Text(routine.name)
                        .font(.system(size: 19, weight: .bold))
                }
                Text(routine.exercises.isEmpty ? "No exercises yet" : routine.exercises.map(\.name).joined(separator: " · "))
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(2)
            }
            Spacer()
            Text(number)
                .font(.system(size: 44, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(Theme.ghost)
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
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
                            let selected = routine.symbol == s
                            Button { routine.symbol = s } label: {
                                Image(systemName: s)
                                    .font(.system(size: 18))
                                    .frame(width: 46, height: 46)
                                    .foregroundStyle(selected ? Theme.bg : Theme.muted)
                                    .background(selected ? Theme.ink : Theme.field,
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
                                .foregroundStyle(Theme.muted)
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
                    WeightField(value: $exercise.weight)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                    Text(unit).foregroundStyle(Theme.muted)
                }
                Picker("Increase by", selection: $exercise.increment) {
                    ForEach([0.5, 1, 1.25, 2, 2.5, 5, 10], id: \.self) { v in
                        Text("\(fmt(v)) \(unit)").tag(v)
                    }
                }
            }
            Section("Rest timer") {
                Stepper("\(clock(Double(exercise.restSeconds))) min",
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
