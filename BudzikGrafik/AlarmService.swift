import AlarmKit
import Foundation
import Observation
import SwiftUI

/// Obsługa prawdziwych budzików systemowych przez AlarmKit (iOS 26+).
/// Takie budziki dzwonią mimo trybu cichego i Focus, także gdy aplikacja
/// jest zamknięta.
@MainActor
@Observable
final class AlarmService {
    private(set) var authorizationState: AlarmManager.AuthorizationState =
        AlarmManager.shared.authorizationState

    var isAuthorized: Bool { authorizationState == .authorized }
    var isDenied: Bool { authorizationState == .denied }

    func refreshAuthorizationState() {
        authorizationState = AlarmManager.shared.authorizationState
    }

    /// Prosi system o zgodę na budziki. Zwraca true, gdy zgoda jest udzielona.
    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            authorizationState = try await AlarmManager.shared.requestAuthorization()
        } catch {
            refreshAuthorizationState()
        }
        return isAuthorized
    }

    /// Planuje (lub nadpisuje) budzik w systemie.
    func schedule(_ budzik: Budzik) async throws {
        let label = budzik.label.isEmpty ? "Budzik" : budzik.label
        let hasSnooze = budzik.snoozeMinutes > 0

        let alert = Self.makeAlert(
            title: "\(label)",
            secondaryButton: hasSnooze
                ? AlarmButton(text: "Drzemka", textColor: .white, systemImageName: "zzz")
                : nil,
            secondaryButtonBehavior: hasSnooze ? .countdown : nil
        )

        let presentation: AlarmPresentation
        if hasSnooze {
            // Odliczanie drzemki pokazuje Live Activity z widget extension.
            let countdown = AlarmPresentation.Countdown(
                title: "\(label)",
                pauseButton: nil
            )
            let paused = AlarmPresentation.Paused(
                title: "Drzemka wstrzymana",
                resumeButton: AlarmButton(
                    text: "Wznów", textColor: .green, systemImageName: "play.fill"
                )
            )
            presentation = AlarmPresentation(alert: alert, countdown: countdown, paused: paused)
        } else {
            presentation = AlarmPresentation(alert: alert)
        }

        let attributes = AlarmAttributes(
            presentation: presentation,
            metadata: BudzikMetadata(label: label),
            tintColor: .orange
        )

        let configuration = AlarmManager.AlarmConfiguration(
            countdownDuration: hasSnooze
                ? Alarm.CountdownDuration(
                    preAlert: nil,
                    postAlert: TimeInterval(budzik.snoozeMinutes * 60)
                )
                : nil,
            schedule: .fixed(budzik.date),
            attributes: attributes,
            sound: .default
        )

        _ = try await AlarmManager.shared.schedule(id: budzik.id, configuration: configuration)
    }

    /// Anuluje budzik w systemie. Brak budzika w systemie nie jest błędem.
    func cancel(id: UUID) {
        try? AlarmManager.shared.cancel(id: id)
    }

    /// Po starcie aplikacji upewnia się, że włączone, przyszłe budziki
    /// są zaplanowane w systemie.
    func syncAll(_ budziki: [Budzik]) async {
        refreshAuthorizationState()
        guard isAuthorized else { return }
        for budzik in budziki where budzik.isEnabled && budzik.date > Date() {
            try? await schedule(budzik)
        }
    }

    /// iOS 26.1+ ma systemowy przycisk Stop; iOS 26.0 wymaga własnego.
    private static func makeAlert(
        title: LocalizedStringResource,
        secondaryButton: AlarmButton?,
        secondaryButtonBehavior: AlarmPresentation.Alert.SecondaryButtonBehavior?
    ) -> AlarmPresentation.Alert {
        if #available(iOS 26.1, *) {
            return AlarmPresentation.Alert(
                title: title,
                secondaryButton: secondaryButton,
                secondaryButtonBehavior: secondaryButtonBehavior
            )
        } else {
            return AlarmPresentation.Alert(
                title: title,
                stopButton: AlarmButton(
                    text: "Stop", textColor: .white, systemImageName: "stop.fill"
                ),
                secondaryButton: secondaryButton,
                secondaryButtonBehavior: secondaryButtonBehavior
            )
        }
    }
}
