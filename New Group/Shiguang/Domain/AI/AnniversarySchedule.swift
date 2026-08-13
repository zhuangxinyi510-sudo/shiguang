import Foundation

struct AnniversaryCalendarEntry: Equatable, Sendable {
  let recordID: UUID
  let title: String
  let startDate: Date
}

enum AnniversarySchedule {
  static func nextTrigger(
    originalDate: Date,
    now: Date,
    leadDays: Int,
    calendar: Calendar = .shiguang
  ) -> Date? {
    let original = calendar.dateComponents([.month, .day], from: originalDate)
    let currentYear = calendar.component(.year, from: now)

    for year in currentYear...(currentYear + 2) {
      guard let anniversary = anniversaryDate(
        year: year,
        month: original.month,
        day: original.day,
        calendar: calendar
      ), let trigger = calendar.date(
        byAdding: .day,
        value: -max(0, leadDays),
        to: anniversary
      ) else { continue }

      if trigger > now {
        return trigger
      }
    }
    return nil
  }

  static func upcomingCalendarEntries(
    records: [GrowthRecord],
    now: Date = Date(),
    limit: Int = 32,
    calendar: Calendar = .shiguang
  ) -> [AnniversaryCalendarEntry] {
    records
      .filter { record in
        record.tags.contains("第一次")
          && !record.tags.contains(where: { $0.hasPrefix("AI自动回顾:") })
      }
      .compactMap { record in
        guard let startDate = nextTrigger(
          originalDate: record.createdAt,
          now: now,
          leadDays: 0,
          calendar: calendar
        ) else { return nil }
        let normalizedTitle = record.title?.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = if let normalizedTitle, !normalizedTitle.isEmpty {
          normalizedTitle
        } else {
          "成长纪念日"
        }
        return AnniversaryCalendarEntry(
          recordID: record.id,
          title: title,
          startDate: startDate
        )
      }
      .sorted { lhs, rhs in
        if lhs.startDate == rhs.startDate {
          return lhs.recordID.uuidString < rhs.recordID.uuidString
        }
        return lhs.startDate < rhs.startDate
      }
      .prefix(max(0, limit))
      .map { $0 }
  }

  private static func anniversaryDate(
    year: Int,
    month: Int?,
    day: Int?,
    calendar: Calendar
  ) -> Date? {
    guard let month, let day else { return nil }
    if month == 2, day == 29,
       calendar.range(of: .day, in: .month, for: calendar.date(
         from: DateComponents(year: year, month: 2, day: 1)
       )!)?.contains(29) != true {
      return calendar.date(from: DateComponents(year: year, month: 2, day: 28, hour: 9))
    }
    return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 9))
  }
}
