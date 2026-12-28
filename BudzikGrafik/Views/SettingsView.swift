import SwiftUI

struct SettingsView: View {
    @Environment(BudzikStore.self) private var store
    @Environment(AlarmService.self) private var alarmService

    var body: some View {
        @Bindable var store = store

        NavigationStack {
            Form {
                Section("Budzenie przed zmianą") {
                    Stepper(
                        value: $store.settings.wakeMinutesBefore,
                        in: 0...720, step: 5
                    ) {
                        Text("Budź \(store.settings.wakeMinutesBefore) min przed zmianą")
                    }
                    Toggle(
                        "Osobne czasy dla rodzajów zmian",
                        isOn: $store.settings.useSeparateOffsets
                    )
                    if store.settings.useSeparateOffsets {
                        Stepper(value: $store.settings.morningOffset, in: 0...720, step: 5) {
                            Text("Zmiana poranna: \(store.settings.morningOffset) min")
                        }
                        Stepper(value: $store.settings.afternoonOffset, in: 0...720, step: 5) {
                            Text("Zmiana popołudniowa: \(store.settings.afternoonOffset) min")
                        }
                        Stepper(value: $store.settings.nightOffset, in: 0...720, step: 5) {
                            Text("Zmiana nocna: \(store.settings.nightOffset) min")
                        }
                    }
                    Text("Te ustawienia działają przy imporcie grafiku. W podglądzie każdą godzinę możesz jeszcze poprawić ręcznie.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Drzemka") {
                    Stepper(
                        value: $store.settings.defaultSnoozeMinutes,
                        in: 0...30, step: 1
                    ) {
                        Text(store.settings.defaultSnoozeMinutes == 0
                             ? "Domyślnie bez drzemki"
                             : "Domyślna drzemka: \(store.settings.defaultSnoozeMinutes) min")
                    }
                }

                Section("Zgoda na budziki") {
                    switch alarmService.authorizationState {
                    case .authorized:
                        Label("Zgoda udzielona", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    case .denied:
                        Label("Zgoda wyłączona", systemImage: "xmark.circle.fill")
                            .foregroundStyle(.red)
                        Button("Otwórz Ustawienia iPhone'a") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                    default:
                        Text("Aplikacja nie pytała jeszcze o zgodę.")
                            .foregroundStyle(.secondary)
                        Button("Zezwól na budziki") {
                            Task { await alarmService.requestAuthorization() }
                        }
                    }
                    Text("Budziki ustawia system iOS (AlarmKit). Dzwonią mimo trybu cichego i Focus, także przy zamkniętej aplikacji.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("O aplikacji") {
                    Text("Budzik Grafik działa w całości na telefonie. Budziki planuje wyłącznie ta aplikacja przez AlarmKit — nie ma budzików ani powiadomień z Muse. Zdjęcie grafiku wgrywasz tylko tutaj, w aplikacji; jest odczytywane na urządzeniu i nigdzie nie jest wysyłane. Dane zapisują się tylko lokalnie.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Ustawienia")
            .onChange(of: store.settings) { _, _ in
                store.saveSettings()
            }
            .onAppear { alarmService.refreshAuthorizationState() }
        }
    }
}
