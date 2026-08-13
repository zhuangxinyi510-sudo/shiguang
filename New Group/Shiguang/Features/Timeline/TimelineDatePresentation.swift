import Foundation

enum TimelineDatePresentation {
  private static let locale = Locale(identifier: "zh_Hans_CN")

  static func fullDate(
    _ date: Date,
    calendar: Calendar = .shiguang
  ) -> String {
    var style = Date.FormatStyle.dateTime.year().month().day()
    style.locale = locale
    style.calendar = calendar
    style.timeZone = calendar.timeZone
    return date.formatted(style)
  }

  static func yearMonth(
    _ date: Date,
    calendar: Calendar = .shiguang
  ) -> String {
    var style = Date.FormatStyle.dateTime.year().month()
    style.locale = locale
    style.calendar = calendar
    style.timeZone = calendar.timeZone
    return date.formatted(style)
  }
}

enum TimelineCalendarPresentation {
  static func months(
    containing dates: [Date],
    through now: Date,
    calendar: Calendar = .shiguang
  ) -> [Date] {
    guard
      let currentMonth = monthStart(for: now, calendar: calendar),
      let currentYear = calendar.date(
        from: calendar.dateComponents([.year], from: now)
      )
    else {
      return []
    }

    let earliestRecordMonth = dates.min().flatMap {
      monthStart(for: $0, calendar: calendar)
    }
    let firstMonth = min(currentYear, earliestRecordMonth ?? currentYear)
    let monthCount = max(
      0,
      calendar.dateComponents([.month], from: firstMonth, to: currentMonth).month ?? 0
    )

    return (0...monthCount).compactMap { offset in
      calendar.date(byAdding: .month, value: -offset, to: currentMonth)
    }
  }

  static func days(
    in monthDate: Date,
    calendar: Calendar = .shiguang
  ) -> [Int?] {
    guard
      let range = calendar.range(of: .day, in: .month, for: monthDate),
      let firstDay = monthStart(for: monthDate, calendar: calendar)
    else {
      return []
    }

    let leadingEmptyDays = calendar.component(.weekday, from: firstDay) - 1
    return Array(repeating: nil, count: leadingEmptyDays) + range.map(Optional.some)
  }

  private static func monthStart(
    for date: Date,
    calendar: Calendar
  ) -> Date? {
    calendar.date(from: calendar.dateComponents([.year, .month], from: date))
  }
}
