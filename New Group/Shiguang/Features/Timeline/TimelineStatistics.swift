import Foundation

struct TimelineStatistics: Sendable {
  let records: [GrowthRecord]
  let calendar: Calendar

  init(
    records: [GrowthRecord],
    calendar: Calendar = .shiguang
  ) {
    self.records = records
    self.calendar = calendar
  }

  var distinctRecordDayCount: Int {
    Set(records.map { calendar.startOfDay(for: $0.createdAt) }).count
  }

  func distinctRecordDayCount(inYear year: Int) -> Int {
    Set<Date>(records.compactMap { record in
      guard calendar.component(.year, from: record.createdAt) == year else { return nil }
      return calendar.startOfDay(for: record.createdAt)
    }).count
  }

  func distinctRecordDayCount(year: Int, month: Int) -> Int {
    recordedDays(year: year, month: month).count
  }

  func recordCount(inYear year: Int) -> Int {
    records.lazy.filter { calendar.component(.year, from: $0.createdAt) == year }.count
  }

  func recordCount(year: Int, month: Int) -> Int {
    records.lazy.filter {
      calendar.component(.year, from: $0.createdAt) == year
        && calendar.component(.month, from: $0.createdAt) == month
    }.count
  }

  func monthFraction(year: Int, month: Int) -> Double {
    let annualCount = recordCount(inYear: year)
    guard annualCount > 0 else { return 0 }
    return Double(recordCount(year: year, month: month)) / Double(annualCount)
  }

  func monthlyRecordCounts(inYear year: Int) -> [Int] {
    (1...12).map { month in
      recordCount(year: year, month: month)
    }
  }

  func mediaRecordCount(inYear year: Int) -> Int {
    records.lazy.filter { record in
      calendar.component(.year, from: record.createdAt) == year
        && (record.kind == .photo || record.kind == .video)
    }.count
  }

  func audioRecordCount(inYear year: Int) -> Int {
    records.lazy.filter { record in
      calendar.component(.year, from: record.createdAt) == year
        && record.kind == .audio
    }.count
  }

  func firstMomentCount(inYear year: Int) -> Int {
    records.lazy.filter { record in
      calendar.component(.year, from: record.createdAt) == year
        && record.tags.contains("第一次")
    }.count
  }

  func recordedDays(year: Int, month: Int) -> Set<Int> {
    Set(records.compactMap { record in
      guard calendar.component(.year, from: record.createdAt) == year,
            calendar.component(.month, from: record.createdAt) == month else {
        return nil
      }
      return calendar.component(.day, from: record.createdAt)
    })
  }
}

extension Calendar {
  static var shiguang: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = Locale(identifier: "zh_Hans_CN")
    calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    return calendar
  }
}
