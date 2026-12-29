import Foundation

/// Times and days as the chats list and the chat show them. Pure: `now`, the calendar and the locale are
/// passed in.
enum ChatTime {
    /// The list's trailing time: today the clock in the user's own format, yesterday "Yesterday", within a week the weekday, else the date.
    static func listLabel(
        for date: Date,
        now: Date,
        calendar: Calendar = .current,
        locale: Locale = .current
    ) -> String {
        if calendar.isDate(date, inSameDayAs: now) {
            return date.formatted(Date.FormatStyle(
                date: .omitted,
                time: .shortened,
                locale: locale,
                calendar: calendar,
                timeZone: calendar.timeZone))
        }
        if isYesterday(date, now, calendar) {
            return "Yesterday"
        }
        let from = calendar.startOfDay(for: date)
        let days = calendar.dateComponents([.day], from: from, to: calendar.startOfDay(for: now)).day ?? 0
        if days > 0 && days < 7 {
            return format("EEE", date, calendar, locale)
        }
        return dateLabel(date, calendar, locale)
    }

    /// The day pill's text: "Today", "Yesterday" or the date.
    static func dayLabel(
        for date: Date,
        now: Date,
        calendar: Calendar = .current,
        locale: Locale = .current
    ) -> String {
        if calendar.isDate(date, inSameDayAs: now) {
            return "Today"
        }
        if isYesterday(date, now, calendar) {
            return "Yesterday"
        }
        return dateLabel(date, calendar, locale)
    }

    private static func isYesterday(_ date: Date, _ now: Date, _ calendar: Calendar) -> Bool {
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: now) else {
            return false
        }
        return calendar.isDate(date, inSameDayAs: yesterday)
    }

    private static func dateLabel(_ date: Date, _ calendar: Calendar, _ locale: Locale) -> String {
        let formatter = formatter(calendar, locale)
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    private static func format(_ pattern: String, _ date: Date, _ calendar: Calendar, _ locale: Locale) -> String {
        let formatter = formatter(calendar, locale)
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }

    private static func formatter(_ calendar: Calendar, _ locale: Locale) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = locale
        formatter.timeZone = calendar.timeZone
        return formatter
    }
}
