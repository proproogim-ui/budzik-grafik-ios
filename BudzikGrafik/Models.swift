import Foundation

enum ShiftKind: String, Codable, CaseIterable, Identifiable {
    case poranna
    case popoludniowa
    case nocna
    case inna

    var id: String { rawValue }

    var label: String {
        switch self {
        case .poranna: return "zmiana poranna"
        case .popoludniowa: return "zmiana popołudniowa"
        case .nocna: return "zmiana nocna"
        case .inna: return "zmiana"
        }
    }

    /// Klasyfikacja zmiany po godzinie rozpoczęcia.
    static func from(startHour hour: Int) -> ShiftKind {
        switch hour {
        case 4...11: return .poranna
        case 12...19: return .popoludniowa
        default: return .nocna
        }
    }
}

enum BudzikSource: String, Codable {
    case reczny
    case grafik
}

/// Jeden budzik zapisany w aplikacji. `id` jest jednocześnie
/// identyfikatorem alarmu w AlarmKit.
struct Budzik: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    /// Data i godzina dzwonienia.
    var date: Date
    var label: String
    /// Drzemka w minutach; 0 = bez drzemki.
    var snoozeMinutes: Int = 9
    var isEnabled: Bool = true
    /// Początek zmiany (jeśli budzik pochodzi z grafiku).
    var shiftStart: Date?
    var shiftKind: ShiftKind?
    var source: BudzikSource = .reczny
}

/// Propozycja budzika z parsera grafiku. Nic nie jest planowane,
/// dopóki użytkownik nie zatwierdzi podglądu.
struct DraftBudzik: Identifiable, Equatable {
    var id: UUID = UUID()
    var alarmDate: Date
    var shiftStart: Date
    var shiftKind: ShiftKind
    var label: String
    var snoozeMinutes: Int = 9
    var include: Bool = true
}

struct AppSettings: Codable, Equatable {
    /// Ile minut przed zmianą budzić (domyślnie 90).
    var wakeMinutesBefore: Int = 90
    /// Osobne przesunięcia dla rodzajów zmian.
    var useSeparateOffsets: Bool = false
    var morningOffset: Int = 90
    var afternoonOffset: Int = 90
    var nightOffset: Int = 120
    /// Domyślna drzemka dla nowych budzików (minuty, 0 = brak).
    var defaultSnoozeMinutes: Int = 9

    func offsetMinutes(for kind: ShiftKind) -> Int {
        guard useSeparateOffsets else { return wakeMinutesBefore }
        switch kind {
        case .poranna: return morningOffset
        case .popoludniowa: return afternoonOffset
        case .nocna: return nightOffset
        case .inna: return wakeMinutesBefore
        }
    }
}

enum PolishDate {
    static let locale = Locale(identifier: "pl_PL")

    static func dayAndDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "EEEE, d MMMM yyyy"
        return f.string(from: date)
    }

    static func shortDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "EEE d.MM"
        return f.string(from: date)
    }

    static func time(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    static func monthTitle(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "LLLL yyyy"
        return f.string(from: date).capitalized(with: locale)
    }
}
