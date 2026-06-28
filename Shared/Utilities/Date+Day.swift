import Foundation

extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    func isSameDay(as other: Date) -> Bool {
        Calendar.current.isDate(self, inSameDayAs: other)
    }

    func addingDays(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: startOfDay) ?? self
    }

    static func daysBetween(_ start: Date, and end: Date) -> Int {
        let startDay = start.startOfDay
        let endDay = end.startOfDay
        return Calendar.current.dateComponents([.day], from: startDay, to: endDay).day ?? 0
    }
}

extension Calendar {
    func weekdayIndex(for date: Date, weekStartsOnSunday: Bool) -> Int {
        let weekday = component(.weekday, from: date.startOfDay)
        if weekStartsOnSunday {
            return weekday - 1
        }
        let mondayBased = (weekday + 5) % 7
        return mondayBased
    }
}

#if canImport(SwiftUI)
import SwiftUI

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r, g, b: Double
        switch hex.count {
        case 6:
            r = Double((int >> 16) & 0xFF) / 255
            g = Double((int >> 8) & 0xFF) / 255
            b = Double(int & 0xFF) / 255
        default:
            r = 0.2
            g = 0.78
            b = 0.18
        }
        self.init(red: r, green: g, blue: b)
    }
}
#endif
