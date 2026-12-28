import SwiftUI

struct AlarmListView: View {
    @Environment(BudzikStore.self) private var store
    @Environment(AlarmService.self) private var alarmService

    @State private var editingBudzik: Budzik?
    @State private var isAdding = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                if !alarmService.isAuthorized {
                    Section {
                        AuthorizationBanner()
                    }
                }

                Section("Nadchodzące") {
                    if store.upcoming.isEmpty {
                        Text("Brak zaplanowanych budzików. Dodaj ręcznie albo wgraj zdjęcie grafiku.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(store.upcoming) { budzik in
                        row(budzik)
                    }
                }

                if !store.inactive.isEmpty {
                    Section("Wyłączone i minione") {
                        ForEach(store.inactive) { budzik in
                            row(budzik)
                        }
                    }
                }
            }
            .navigationTitle("Budziki")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isAdding = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Dodaj budzik")
                }
            }
            .sheet(isPresented: $isAdding) {
                AlarmEditView(budzik: nil) { newBudzik in
                    Task { await save(newBudzik, isNew: true) }
                }
            }
            .sheet(item: $editingBudzik) { budzik in
                AlarmEditView(budzik: budzik) { updated in
                    Task { await save(updated, isNew: false) }
                }
            }
            .alert("Nie udało się zaplanować budzika", isPresented: errorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .onAppear { alarmService.refreshAuthorizationState() }
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }

    private func row(_ budzik: Budzik) -> some View {
        HStack(spacing: 12) {
            Button {
                editingBudzik = budzik
            } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(PolishDate.time(budzik.date))
                    .font(.title2.bold())
                    .monospacedDigit()
                Text(PolishDate.dayAndDate(budzik.date))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(budzik.label)
                    .font(.subheadline)
                if let shiftStart = budzik.shiftStart {
                    Text("Zmiana od \(PolishDate.time(shiftStart))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if budzik.snoozeMinutes > 0 {
                    Text("Drzemka \(budzik.snoozeMinutes) min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            Toggle("", isOn: enabledBinding(for: budzik))
                .labelsHidden()
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                alarmService.cancel(id: budzik.id)
                store.remove(id: budzik.id)
            } label: {
                Label("Usuń", systemImage: "trash")
            }
        }
    }

    private func enabledBinding(for budzik: Budzik) -> Binding<Bool> {
        Binding(
            get: { budzik.isEnabled },
            set: { newValue in
                var updated = budzik
                updated.isEnabled = newValue
                Task { await save(updated, isNew: false) }
            }
        )
    }

    private func save(_ budzik: Budzik, isNew: Bool) async {
        if budzik.isEnabled && budzik.date > Date() {
            if await alarmService.requestAuthorization() {
                do {
                    try await alarmService.schedule(budzik)
                } catch {
                    errorMessage = error.localizedDescription
                    return
                }
            } else {
                errorMessage = "Aplikacja nie ma zgody na budziki. Włącz ją w Ustawieniach iPhone'a."
                return
            }
        } else {
            alarmService.cancel(id: budzik.id)
        }

        if isNew {
            store.add(budzik)
        } else {
            store.update(budzik)
        }
    }
}

struct AuthorizationBanner: View {
    @Environment(AlarmService.self) private var alarmService

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Budziki systemowe", systemImage: "alarm.waves.left.and.right")
                .font(.headline)
            if alarmService.isDenied {
                Text("Zgoda na budziki jest wyłączona. Bez niej budziki nie zadzwonią. Włącz ją w Ustawieniach iPhone'a w sekcji tej aplikacji.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Otwórz Ustawienia") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            } else {
                Text("Pozwól aplikacji ustawiać prawdziwe budziki, które dzwonią mimo trybu cichego i Focus.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Zezwól na budziki") {
                    Task { await alarmService.requestAuthorization() }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(.vertical, 4)
    }
}
