import SwiftUI

struct AlarmEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(BudzikStore.self) private var store

    let budzik: Budzik?
    let onSave: (Budzik) -> Void

    @State private var date: Date
    @State private var label: String
    @State private var snoozeMinutes: Int
    @State private var isEnabled: Bool

    init(budzik: Budzik?, onSave: @escaping (Budzik) -> Void) {
        self.budzik = budzik
        self.onSave = onSave
        _date = State(initialValue: budzik?.date ?? Self.defaultDate())
        _label = State(initialValue: budzik?.label ?? "Budzik")
        _snoozeMinutes = State(initialValue: budzik?.snoozeMinutes ?? 9)
        _isEnabled = State(initialValue: budzik?.isEnabled ?? true)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Data i godzina") {
                    DatePicker(
                        "Budzik",
                        selection: $date,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .environment(\.locale, PolishDate.locale)
                    if date <= Date() {
                        Text("Ta data już minęła — budzik się nie włączy.")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }

                Section("Opis") {
                    TextField("Etykieta", text: $label)
                }

                Section("Drzemka") {
                    Stepper(value: $snoozeMinutes, in: 0...30, step: 1) {
                        Text(snoozeMinutes == 0
                             ? "Bez drzemki"
                             : "Drzemka: \(snoozeMinutes) min")
                    }
                }

                Section {
                    Toggle("Włączony", isOn: $isEnabled)
                }
            }
            .navigationTitle(budzik == nil ? "Nowy budzik" : "Edytuj budzik")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zapisz") {
                        var result = budzik ?? Budzik(
                            date: date,
                            label: label,
                            snoozeMinutes: store.settings.defaultSnoozeMinutes
                        )
                        result.date = date
                        result.label = label.trimmingCharacters(in: .whitespaces)
                        result.snoozeMinutes = snoozeMinutes
                        result.isEnabled = isEnabled
                        onSave(result)
                        dismiss()
                    }
                }
            }
        }
    }

    private static func defaultDate() -> Date {
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        return calendar.date(
            bySettingHour: 6, minute: 0, second: 0, of: tomorrow
        ) ?? tomorrow
    }
}
