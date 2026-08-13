import Foundation

struct AutomaticReviewPeriod: Equatable, Sendable {
  let key: String
  let records: [GrowthRecord]
}

struct AutomaticReviewPlanner: Sendable {
  static let retryCooldown: TimeInterval = 12 * 60 * 60
  let calendar: Calendar

  init(calendar: Calendar = .shiguang) {
    self.calendar = calendar
  }

  static func shouldAttempt(lastAttempt: Date?, now: Date) -> Bool {
    guard let lastAttempt else { return true }
    return now.timeIntervalSince(lastAttempt) >= retryCooldown
  }

  func dueMonthlyReviews(
    records: [GrowthRecord],
    completedPeriodKeys: Set<String>,
    now: Date
  ) -> [AutomaticReviewPeriod] {
    let current = calendar.dateComponents([.year, .month], from: now)
    let grouped = Dictionary(grouping: records) { record in
      let components = calendar.dateComponents([.year, .month], from: record.createdAt)
      return Self.monthKey(year: components.year ?? 0, month: components.month ?? 0)
    }

    return grouped.compactMap { key, periodRecords in
      guard !completedPeriodKeys.contains(key),
            let period = Self.components(fromMonthKey: key),
            Self.isEarlier(period, than: current) else { return nil }
      return AutomaticReviewPeriod(
        key: key,
        records: periodRecords.sorted { $0.createdAt < $1.createdAt }
      )
    }
    .sorted { $0.key < $1.key }
  }

  private static func monthKey(year: Int, month: Int) -> String {
    String(format: "month.%04d-%02d", year, month)
  }

  private static func components(fromMonthKey key: String) -> DateComponents? {
    let value = key.replacingOccurrences(of: "month.", with: "")
    let parts = value.split(separator: "-").compactMap { Int($0) }
    guard parts.count == 2 else { return nil }
    return DateComponents(year: parts[0], month: parts[1])
  }

  private static func isEarlier(_ lhs: DateComponents, than rhs: DateComponents) -> Bool {
    guard let leftYear = lhs.year, let leftMonth = lhs.month,
          let rightYear = rhs.year, let rightMonth = rhs.month else { return false }
    return (leftYear, leftMonth) < (rightYear, rightMonth)
  }
}
