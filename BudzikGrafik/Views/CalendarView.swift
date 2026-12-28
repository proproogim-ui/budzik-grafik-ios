import SwiftUI

struct CalendarView: View {
    @Environment(BudzikStore.self) private var store

    @State private var visibleMonth: Date = Calendar.current.startOfMonth(for: Date())
    @State private var selectedDay: Date = Calendar.current.startOfDay(for: Date())

    private var calendar: Calendar {
        var calendar = Calendar.current
        calendar.locale = PolishDate.locale
        calendar.firstWeekday = 2 // poniedziałek
        return calendar
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    monthHeader
                    weekdayHeader
                    monthGrid
                    Divider()
                    dayDetails
                }
                .padding()
            }
            .navigationTitle("Kalendarz")
        }
    }

    private var monthHeader: some View {
        HStack {
            Button {
                moveMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
            }
            .accessibilityLabel("Poprzedni miesiąc")

            Spacer()
            Text(PolishDate.monthTitle(visibleMonth))
                .font(.headline)
            Spacer()

            Button {
                moveMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
            }
            .accessibilityLabel("Następny miesiąc")
        }
    }

    private var weekdayHeader: some View {
        HStack {
            ForEach(["pn", "wt", "śr", "cz", "pt", "sb", "nd"], id: \.self) { day in
                Text(day)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var monthGrid: some View {
        let days = daysInGrid()
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                if let day {
                    dayCell(day)
                } else {
                    Color.clear.frame(height: 44)
                }
            }
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let dayBudziki = store.budziki(onDay: day)
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
        let isToday = calendar.isDateInToday(day)

        return Button {
            selectedDay = day
        } label: {
            VStack(spacing: 2) {
                Text("\(calendar.component(.day, from: day))")
                    .font(.body)
                    .fontWeight(isToday ? .bold : .regular)
                HStack(spacing: 2) {
                    ForEach(dayBudziki.prefix(3)) { budzik in
                        Circle()
                            .fill(budzik.isEnabled ? Color.orange : Color.gray)
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? Color.orange.opacity(0.25) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }

    private var dayDetails: some View {
        let dayBudziki = store.budziki(onDay: selectedDay)
        return VStack(alignment: .leading, spacing: 8) {
            Text(PolishDate.dayAndDate(selectedDay))
                .font(.headline)
            if dayBudziki.isEmpty {
                Text("Brak budzików tego dnia.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(dayBudziki) { budzik in
                    HStack {
                        Image(systemName: budzik.isEnabled ? "alarm.fill" : "alarm")
                            .foregroundStyle(budzik.isEnabled ? .orange : .gray)
                        Text(PolishDate.time(budzik.date))
                            .bold()
                            .monospacedDigit()
                        Text(budzik.label)
                        Spacer()
                        if let shiftStart = budzik.shiftStart {
                            Text("zmiana \(PolishDate.time(shiftStart))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func moveMonth(by value: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: value, to: visibleMonth) {
            visibleMonth = calendar.startOfMonth(for: newMonth)
        }
    }

    /// Dni miesiąca z pustymi polami na początku (tydzień od poniedziałku).
    private func daysInGrid() -> [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: visibleMonth) else {
            return []
        }
        let firstDay = calendar.startOfMonth(for: visibleMonth)
        let weekday = calendar.component(.weekday, from: firstDay) // 1 = niedziela
        let leadingBlanks = (weekday + 5) % 7 // poniedziałek = 0

        var days: [Date?] = Array(repeating: nil, count: leadingBlanks)
        for dayNumber in range {
            days.append(calendar.date(byAdding: .day, value: dayNumber - 1, to: firstDay))
        }
        return days
    }
}

extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        let components = dateComponents([.year, .month], from: date)
        return self.date(from: components) ?? startOfDay(for: date)
    }
}
