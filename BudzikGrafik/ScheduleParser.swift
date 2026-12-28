import Foundation

struct ScheduleParseResult {
    var drafts: [DraftBudzik] = []
    var freeDays: [Date] = []
    var unrecognizedLines: [String] = []
    var month: Int
    var year: Int
}

/// Parser grafiku pracy z tekstu OCR.
///
/// Rozpoznaje między innymi:
/// - pełne daty: „12.01.2027 6:00-14:00”, „12 stycznia – zmiana nocna”
/// - dzień miesiąca: „12 pn 6-14”, „13 wt 14:00-22:00”, „14 śr wolne”
/// - kody zmian: R (ranna 6:00), P (popołudnie 14:00), N (noc 22:00),
///   W / wolne / urlop / L4 (dzień wolny, bez budzika)
/// - siatkę miesiąca: wiersz dni „1 2 3 … 31” i pod nim wiersz kodów „R R W P …”
///
/// Wynik to tylko propozycja. Aplikacja pokazuje podgląd do edycji
/// i nic nie planuje bez zatwierdzenia przez użytkownika.
enum ScheduleParser {
    private static let monthNames: [(names: [String], month: Int)] = [
        (["styczeń", "stycznia", "sty"], 1),
        (["luty", "lutego", "lut"], 2),
        (["marzec", "marca", "mar"], 3),
        (["kwiecień", "kwietnia", "kwi"], 4),
        (["maj", "maja"], 5),
        (["czerwiec", "czerwca", "cze"], 6),
        (["lipiec", "lipca", "lip"], 7),
        (["sierpień", "sierpnia", "sie"], 8),
        (["wrzesień", "września", "wrz"], 9),
        (["październik", "października", "paź"], 10),
        (["listopad", "listopada", "lis"], 11),
        (["grudzień", "grudnia", "gru"], 12),
    ]

    /// Domyślne godziny startu dla kodów zmian. W podglądzie można je poprawić.
    private static let codeStartHour: [String: Int] = [
        "r": 6, "p": 14, "n": 22,
    ]

    static func parse(
        lines: [String],
        settings: AppSettings,
        referenceDate: Date = Date()
    ) -> ScheduleParseResult {
        let calendar = Calendar.current
        let (month, year) = detectMonthYear(lines: lines, referenceDate: referenceDate)
        var result = ScheduleParseResult(month: month, year: year)

        var shiftsByDay: [Int: (start: Date, kind: ShiftKind)] = [:]
        var freeDayNumbers: Set<Int> = []

        func register(day: Int, startHour: Int, startMinute: Int) {
            guard (1...31).contains(day),
                  shiftsByDay[day] == nil,
                  let start = makeDate(year: year, month: month, day: day,
                                       hour: startHour, minute: startMinute) else { return }
            shiftsByDay[day] = (start, ShiftKind.from(startHour: startHour))
        }

        func registerFree(day: Int) {
            guard (1...31).contains(day) else { return }
            freeDayNumbers.insert(day)
        }

        var index = 0
        while index < lines.count {
            let line = lines[index]
            let lower = line.lowercased()

            // Siatka miesiąca: wiersz dni + wiersz kodów pod spodem.
            if let days = dayNumberRow(line), index + 1 < lines.count,
               let codes = codeRow(lines[index + 1]), codes.count >= min(days.count, 7) {
                for (day, code) in zip(days, codes) {
                    if let hour = codeStartHour[code] {
                        register(day: day, startHour: hour, startMinute: 0)
                    } else {
                        registerFree(day: day)
                    }
                }
                index += 2
                continue
            }

            if parseSingleLine(lower, month: month, year: year,
                               register: register, registerFree: registerFree) {
                index += 1
                continue
            }

            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty, !isHeaderLine(lower) {
                result.unrecognizedLines.append(trimmed)
            }
            index += 1
        }

        // Dni wolne nie dostają budzika, nawet jeśli gdzie indziej wykryto zmianę.
        for day in freeDayNumbers {
            shiftsByDay.removeValue(forKey: day)
            if let date = makeDate(year: year, month: month, day: day, hour: 12, minute: 0) {
                result.freeDays.append(date)
            }
        }
        result.freeDays.sort()

        result.drafts = shiftsByDay
            .sorted { $0.key < $1.key }
            .map { _, shift in
                let offset = settings.offsetMinutes(for: shift.kind)
                let alarmDate = calendar.date(
                    byAdding: .minute, value: -offset, to: shift.start
                ) ?? shift.start
                return DraftBudzik(
                    alarmDate: alarmDate,
                    shiftStart: shift.start,
                    shiftKind: shift.kind,
                    label: "Praca – \(shift.kind.label)",
                    snoozeMinutes: settings.defaultSnoozeMinutes,
                    include: alarmDate > referenceDate
                )
            }

        return result
    }

    // MARK: - Pojedynczy wiersz

    private static func parseSingleLine(
        _ lower: String,
        month: Int,
        year: Int,
        register: (Int, Int, Int) -> Void,
        registerFree: (Int) -> Void
    ) -> Bool {
        guard let day = detectDay(lower, month: month) else { return false }

        if isFreeDay(lower) {
            registerFree(day)
            return true
        }

        // Zakres godzin, np. 6:00-14:00 albo 6-14.
        if let range = firstMatch(
            in: lower,
            pattern: #"(\d{1,2})(?:[:.](\d{2}))?\s*(?:-|–|—|do)\s*(\d{1,2})(?:[:.](\d{2}))?"#
        ), let hour = range[1].flatMap(Int.init), hour <= 23 {
            let minute = range[2].flatMap(Int.init) ?? 0
            register(day, hour, minute)
            return true
        }

        // Pojedyncza godzina, np. 6:00.
        if let time = firstMatch(in: lower, pattern: #"(\d{1,2})[:.](\d{2})"#),
           let hour = time[1].flatMap(Int.init), let minute = time[2].flatMap(Int.init), hour <= 23, minute <= 59 {
            register(day, hour, minute)
            return true
        }

        // Słowa opisujące zmianę.
        if lower.contains("noc") {
            register(day, 22, 0)
            return true
        }
        if lower.contains("popołud") || lower.contains("popolud") {
            register(day, 14, 0)
            return true
        }
        if lower.contains("rann") || lower.contains("porann") || lower.contains("rano") {
            register(day, 6, 0)
            return true
        }

        // Kod zmiany jako osobny token, np. „12 pn R”.
        let tokens = lower.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        for token in tokens {
            if let hour = codeStartHour[token] {
                register(day, hour, 0)
                return true
            }
        }

        return false
    }

    private static func isFreeDay(_ lower: String) -> Bool {
        let markers = ["wolne", "wolny", "urlop", "l4", "off", "dzień wolny"]
        if markers.contains(where: { lower.contains($0) }) { return true }
        let tokens = lower.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        return tokens.contains("w")
    }

    private static func isHeaderLine(_ lower: String) -> Bool {
        let markers = ["grafik", "zmiana", "dzień", "dzien", "data", "godzina", "pracownik"]
        if markers.contains(where: { lower.contains($0) }) { return true }
        return monthNames.contains { entry in
            entry.names.contains { lower.contains($0) }
        }
    }

    // MARK: - Data

    private static func detectDay(_ lower: String, month: Int) -> Int? {
        // Pełna data: 12.01.2027 / 12/01/2027 / 12-01-2027
        if let match = firstMatch(
            in: lower, pattern: #"\b(\d{1,2})[./-](\d{1,2})[./-](\d{4})\b"#
        ), let day = match[1].flatMap(Int.init), let foundMonth = match[2].flatMap(Int.init),
           foundMonth == month, (1...31).contains(day) {
            return day
        }
        // Data ISO: 2027-01-12
        if let match = firstMatch(
            in: lower, pattern: #"\b(\d{4})-(\d{1,2})-(\d{1,2})\b"#
        ), let foundMonth = match[2].flatMap(Int.init), let day = match[3].flatMap(Int.init),
           foundMonth == month, (1...31).contains(day) {
            return day
        }
        // Dzień i miesiąc: 12.01 albo „12 stycznia”
        if let match = firstMatch(in: lower, pattern: #"\b(\d{1,2})[./](\d{1,2})\b"#),
           let day = match[1].flatMap(Int.init), let foundMonth = match[2].flatMap(Int.init),
           foundMonth == month, (1...31).contains(day) {
            return day
        }
        for entry in monthNames where entry.month == month {
            for name in entry.names {
                if let match = firstMatch(in: lower, pattern: #"\b(\d{1,2})\s+"# + name),
                   let day = match[1].flatMap(Int.init), (1...31).contains(day) {
                    return day
                }
            }
        }
        // Sam dzień na początku wiersza: „12 …”, „12. …”, „12 pn …”
        if let match = firstMatch(in: lower, pattern: #"^\s*(\d{1,2})(?:\.|\s|$)"#),
           let day = match[1].flatMap(Int.init), (1...31).contains(day) {
            return day
        }
        return nil
    }

    private static func detectMonthYear(
        lines: [String],
        referenceDate: Date
    ) -> (month: Int, year: Int) {
        let calendar = Calendar.current
        let currentMonth = calendar.component(.month, from: referenceDate)
        let currentYear = calendar.component(.year, from: referenceDate)
        let joined = lines.joined(separator: " ").lowercased()

        // Jawny rok przy nazwie miesiąca, np. „styczeń 2027”.
        for entry in monthNames {
            for name in entry.names where name.count > 3 {
                if let match = firstMatch(
                    in: joined, pattern: name + #"\s+(\d{4})"#
                ), let year = match[1].flatMap(Int.init) {
                    return (entry.month, year)
                }
            }
        }
        // Sama nazwa miesiąca.
        for entry in monthNames {
            for name in entry.names where name.count > 3 {
                if joined.contains(name) {
                    let year = entry.month < currentMonth ? currentYear + 1 : currentYear
                    return (entry.month, year)
                }
            }
        }
        // Format MM.YYYY / MM/YYYY.
        if let match = firstMatch(in: joined, pattern: #"\b(0?[1-9]|1[0-2])[./](\d{4})\b"#),
           let month = match[1].flatMap(Int.init), let year = match[2].flatMap(Int.init) {
            return (month, year)
        }
        return (currentMonth, currentYear)
    }

    private static func makeDate(
        year: Int, month: Int, day: Int, hour: Int, minute: Int
    ) -> Date? {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        guard let date = Calendar.current.date(from: components) else { return nil }
        // Odrzuć nieistniejące dni (np. 31 lutego przesunięte przez kalendarz).
        let check = Calendar.current.dateComponents([.year, .month, .day], from: date)
        guard check.year == year, check.month == month, check.day == day else { return nil }
        return date
    }

    // MARK: - Siatka miesiąca

    /// Wiersz złożony głównie z numerów dni, np. „1 2 3 … 31”.
    private static func dayNumberRow(_ line: String) -> [Int]? {
        let tokens = line.split(whereSeparator: { $0 == " " || $0 == "|" || $0 == "\t" })
        let numbers = tokens.compactMap { Int($0) }.filter { (1...31).contains($0) }
        guard numbers.count >= 7, numbers.count >= tokens.count - 1 else { return nil }
        return numbers
    }

    /// Wiersz kodów zmian, np. „R R W P P N W …”.
    private static func codeRow(_ line: String) -> [String]? {
        let tokens = line.lowercased()
            .split(whereSeparator: { !$0.isLetter })
            .map(String.init)
        let codes = tokens.filter { codeStartHour[$0] != nil || $0 == "w" }
        guard codes.count >= 7, codes.count >= tokens.count - 1 else { return nil }
        return codes
    }

    // MARK: - Regex

    /// Zwraca grupy dopasowania; element 0 to całe dopasowanie,
    /// brakujące grupy opcjonalne to nil.
    private static func firstMatch(in text: String, pattern: String) -> [String?]? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range) else { return nil }
        return (0..<match.numberOfRanges).map { index in
            let groupRange = match.range(at: index)
            guard groupRange.location != NSNotFound,
                  let swiftRange = Range(groupRange, in: text) else { return nil }
            return String(text[swiftRange])
        }
    }
}
