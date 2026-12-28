import PhotosUI
import SwiftUI
import UIKit

struct ImportView: View {
    @Environment(BudzikStore.self) private var store
    @Environment(AlarmService.self) private var alarmService

    @State private var photoItem: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var isProcessing = false
    @State private var showCamera = false

    @State private var ocrLines: [String] = []
    @State private var drafts: [DraftBudzik] = []
    @State private var freeDays: [Date] = []
    @State private var unrecognizedLines: [String] = []
    @State private var detectedMonthTitle: String?

    @State private var errorMessage: String?
    @State private var successMessage: String?
    @State private var isScheduling = false

    private var selectedDrafts: [DraftBudzik] {
        drafts.filter { $0.include && $0.alarmDate > Date() }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Wgraj zdjęcie grafiku pracy tutaj, w aplikacji. Zdjęcie jest odczytywane tylko na tym telefonie (OCR na urządzeniu) i nigdzie nie jest wysyłane. Aplikacja przygotuje propozycję budzików na cały miesiąc. Nic nie zostanie zaplanowane, dopóki nie sprawdzisz podglądu i nie zatwierdzisz.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("Wybierz zdjęcie grafiku", systemImage: "photo.on.rectangle")
                    }

                    if UIImagePickerController.isSourceTypeAvailable(.camera) {
                        Button {
                            showCamera = true
                        } label: {
                            Label("Zrób zdjęcie aparatem", systemImage: "camera.fill")
                        }
                    }

                    if let image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    if isProcessing {
                        HStack {
                            ProgressView()
                            Text("Odczytuję grafik…")
                        }
                    }
                }

                if let detectedMonthTitle {
                    Section("Wykryty miesiąc") {
                        Text(detectedMonthTitle)
                        Text("Budzenie \(store.settings.wakeMinutesBefore) min przed zmianą"
                             + (store.settings.useSeparateOffsets
                                ? " (osobne czasy dla rodzajów zmian włączone)"
                                : ""))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Button("Przelicz godziny budzenia według ustawień") {
                            recalculateAlarmDates()
                        }
                    }
                }

                if !drafts.isEmpty {
                    Section("Podgląd budzików — sprawdź i popraw") {
                        ForEach($drafts) { $draft in
                            draftRow($draft)
                        }
                        .onDelete { offsets in
                            drafts.remove(atOffsets: offsets)
                        }

                        Button {
                            addManualDraft()
                        } label: {
                            Label("Dodaj pozycję ręcznie", systemImage: "plus.circle")
                        }
                    }

                    Section {
                        Button {
                            Task { await approve() }
                        } label: {
                            if isScheduling {
                                HStack {
                                    ProgressView()
                                    Text("Planuję budziki…")
                                }
                            } else {
                                Text("Zatwierdź i zaplanuj \(selectedDrafts.count) budzików")
                                    .bold()
                            }
                        }
                        .disabled(selectedDrafts.isEmpty || isScheduling)
                    }
                }

                if !freeDays.isEmpty {
                    Section("Dni wolne (bez budzika)") {
                        Text(freeDays.map(PolishDate.shortDate).joined(separator: ", "))
                            .font(.subheadline)
                    }
                }

                if !unrecognizedLines.isEmpty {
                    Section("Wiersze, których nie udało się odczytać") {
                        ForEach(unrecognizedLines, id: \.self) { line in
                            Text(line)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text("Jeśli brakuje jakiejś zmiany, dodaj ją ręcznie w podglądzie.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if !ocrLines.isEmpty {
                    Section {
                        DisclosureGroup("Tekst odczytany ze zdjęcia") {
                            ForEach(Array(ocrLines.enumerated()), id: \.offset) { _, line in
                                Text(line)
                                    .font(.caption.monospaced())
                            }
                        }
                    }
                }
            }
            .navigationTitle("Grafik pracy")
            .onChange(of: photoItem) { _, newItem in
                guard let newItem else { return }
                Task { await loadPhoto(newItem) }
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker { captured in
                    image = captured
                    Task { await process(captured) }
                }
                .ignoresSafeArea()
            }
            .alert("Błąd", isPresented: errorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .alert("Gotowe", isPresented: successBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(successMessage ?? "")
            }
        }
    }

    // MARK: - Wiersz podglądu

    private func draftRow(_ draft: Binding<DraftBudzik>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Toggle("", isOn: draft.include)
                    .labelsHidden()
                TextField("Etykieta", text: draft.label)
                    .font(.headline)
            }
            DatePicker(
                "Budzik",
                selection: draft.alarmDate,
                displayedComponents: [.date, .hourAndMinute]
            )
            .environment(\.locale, PolishDate.locale)
            DatePicker(
                "Początek zmiany",
                selection: draft.shiftStart,
                displayedComponents: [.date, .hourAndMinute]
            )
            .environment(\.locale, PolishDate.locale)
            HStack {
                Text(draft.wrappedValue.shiftKind.label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Stepper(
                    value: draft.snoozeMinutes, in: 0...30, step: 1
                ) {
                    Text(draft.wrappedValue.snoozeMinutes == 0
                         ? "Bez drzemki"
                         : "Drzemka \(draft.wrappedValue.snoozeMinutes) min")
                        .font(.caption)
                }
                .fixedSize()
            }
            if draft.wrappedValue.alarmDate <= Date() {
                Text("Ta godzina już minęła — pozycja nie zostanie zaplanowana.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 4)
        .opacity(draft.wrappedValue.include ? 1 : 0.45)
    }

    // MARK: - Akcje

    private func loadPhoto(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let loaded = UIImage(data: data) else {
                errorMessage = "Nie udało się wczytać zdjęcia."
                return
            }
            image = loaded
            await process(loaded)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func process(_ image: UIImage) async {
        isProcessing = true
        defer { isProcessing = false }
        do {
            let lines = try await OCRService.recognizeLines(in: image)
            ocrLines = lines
            let result = ScheduleParser.parse(lines: lines, settings: store.settings)
            drafts = result.drafts
            freeDays = result.freeDays
            unrecognizedLines = result.unrecognizedLines
            if let monthDate = Calendar.current.date(
                from: DateComponents(year: result.year, month: result.month, day: 1)
            ) {
                detectedMonthTitle = PolishDate.monthTitle(monthDate)
            }
            if drafts.isEmpty {
                errorMessage = "Nie wykryto żadnych zmian. Sprawdź, czy zdjęcie jest czytelne i obejmuje cały grafik, albo dodaj budziki ręcznie."
            }
        } catch {
            errorMessage = "Nie udało się odczytać zdjęcia: \(error.localizedDescription)"
        }
    }

    private func recalculateAlarmDates() {
        for index in drafts.indices {
            let offset = store.settings.offsetMinutes(for: drafts[index].shiftKind)
            drafts[index].alarmDate = Calendar.current.date(
                byAdding: .minute, value: -offset, to: drafts[index].shiftStart
            ) ?? drafts[index].alarmDate
            drafts[index].include = drafts[index].alarmDate > Date()
        }
    }

    private func addManualDraft() {
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        let shiftStart = calendar.date(
            bySettingHour: 6, minute: 0, second: 0, of: tomorrow
        ) ?? tomorrow
        let offset = store.settings.offsetMinutes(for: .poranna)
        drafts.append(DraftBudzik(
            alarmDate: calendar.date(byAdding: .minute, value: -offset, to: shiftStart) ?? shiftStart,
            shiftStart: shiftStart,
            shiftKind: .poranna,
            label: "Praca – zmiana poranna",
            snoozeMinutes: store.settings.defaultSnoozeMinutes,
            include: true
        ))
        drafts.sort { $0.alarmDate < $1.alarmDate }
    }

    /// Dopiero tutaj, po zatwierdzeniu podglądu, budziki trafiają do systemu.
    private func approve() async {
        guard await alarmService.requestAuthorization() else {
            errorMessage = "Aplikacja nie ma zgody na budziki. Włącz ją w Ustawieniach iPhone'a w sekcji tej aplikacji i spróbuj ponownie."
            return
        }

        isScheduling = true
        defer { isScheduling = false }

        var scheduled = 0
        var failed = 0
        for draft in selectedDrafts {
            let budzik = Budzik(
                date: draft.alarmDate,
                label: draft.label,
                snoozeMinutes: draft.snoozeMinutes,
                isEnabled: true,
                shiftStart: draft.shiftStart,
                shiftKind: draft.shiftKind,
                source: .grafik
            )
            do {
                try await alarmService.schedule(budzik)
                store.add(budzik)
                scheduled += 1
            } catch {
                failed += 1
            }
        }

        drafts = []
        freeDays = []
        unrecognizedLines = []
        detectedMonthTitle = nil

        successMessage = failed == 0
            ? "Zaplanowano \(scheduled) budzików. Znajdziesz je w zakładce Budziki i w Kalendarzu."
            : "Zaplanowano \(scheduled) budzików, \(failed) nie udało się zaplanować."
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })
    }

    private var successBinding: Binding<Bool> {
        Binding(get: { successMessage != nil }, set: { if !$0 { successMessage = nil } })
    }
}

/// Aparat systemowy do sfotografowania grafiku.
struct CameraPicker: UIViewControllerRepresentable {
    let onCapture: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onCapture: onCapture, dismiss: dismiss)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onCapture: (UIImage) -> Void
        let dismiss: DismissAction

        init(onCapture: @escaping (UIImage) -> Void, dismiss: DismissAction) {
            self.onCapture = onCapture
            self.dismiss = dismiss
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                onCapture(image)
            }
            dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            dismiss()
        }
    }
}
