import Foundation
import Testing
@testable import ThalmeshAppUI

@Suite struct ChatTimeTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private let locale = Locale(identifier: "en_US_POSIX")
    // Wednesday 2024-05-15 12:00 UTC.
    private let now = Date(timeIntervalSince1970: 1_715_774_400)

    private func ago(_ seconds: TimeInterval) -> Date {
        now.addingTimeInterval(-seconds)
    }

    @Test func todayShowsTheClock() {
        let label = ChatTime.listLabel(for: ago(3 * 3600 + 15 * 60), now: now, calendar: calendar, locale: locale)
        #expect(label.hasPrefix("8:45") && label.hasSuffix("AM"))  // the locale's own 12-hour format
        let german = ChatTime.listLabel(
            for: ago(3 * 3600 + 15 * 60), now: now, calendar: calendar, locale: Locale(identifier: "de_DE"))
        #expect(german.hasSuffix("8:45") && !german.contains("AM"))  // its 24-hour format
    }

    @Test func yesterdayAndWeekday() {
        #expect(ChatTime.listLabel(for: ago(86_400), now: now, calendar: calendar, locale: locale) == "Yesterday")
        #expect(ChatTime.listLabel(for: ago(3 * 86_400), now: now, calendar: calendar, locale: locale) == "Sun")
    }

    @Test func olderShowsTheDate() {
        let label = ChatTime.listLabel(for: ago(30 * 86_400), now: now, calendar: calendar, locale: locale)
        #expect(label == "Apr 15, 2024")
    }

    @Test func dayPills() {
        #expect(ChatTime.dayLabel(for: ago(60), now: now, calendar: calendar, locale: locale) == "Today")
        #expect(ChatTime.dayLabel(for: ago(86_400), now: now, calendar: calendar, locale: locale) == "Yesterday")
        #expect(ChatTime.dayLabel(for: ago(9 * 86_400), now: now, calendar: calendar, locale: locale) == "May 6, 2024")
    }
}
