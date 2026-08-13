import Foundation

actor TimelineFixtureRepository: GrowthRecordRepository {
  private var records: [GrowthRecord]

  init(records: [GrowthRecord]) {
    self.records = Self.sorted(records)
  }

  func insert(_ record: GrowthRecord) async throws {
    guard !records.contains(where: { $0.id == record.id }) else {
      throw GrowthRecordRepositoryError.duplicateID
    }
    records = Self.sorted(records + [record])
  }

  func update(_ record: GrowthRecord) async throws {
    guard records.contains(where: { $0.id == record.id }) else {
      throw GrowthRecordRepositoryError.recordNotFound
    }
    records = Self.sorted(
      records.map { $0.id == record.id ? record : $0 }
    )
  }

  func delete(id: UUID) async throws {
    _ = try await deleteAndReturnState(id: id)
  }

  func deleteAndReturnState(id: UUID) async throws -> GrowthRecordDeletion {
    try performDeletion(id: id)
  }


  func deleteAndFinalize(
    id: UUID,
    finalizer: @Sendable (GrowthRecordDeletion) -> [URL]
  ) async throws -> GrowthRecordDeletionResult {
    let deletion = try performDeletion(id: id)
    return GrowthRecordDeletionResult(
      deletion: deletion,
      finalizerFailures: finalizer(deletion)
    )
  }

  private func performDeletion(id: UUID) throws -> GrowthRecordDeletion {
    guard let deletedRecord = records.first(where: { $0.id == id }) else {
      throw GrowthRecordRepositoryError.recordNotFound
    }
    records = records.filter { $0.id != id }
    return GrowthRecordDeletion(
      deletedRecord: deletedRecord,
      remainingRecords: records
    )
  }

  func fetchTimeline() async throws -> [GrowthRecord] {
    records
  }

  static var timelineDefault: TimelineFixtureRepository {
    TimelineFixtureRepository(records: timelineDefaultRecords)
  }

  private static let timelineDefaultRecords: [GrowthRecord] = [
    GrowthRecord(
      id: UUID(uuidString: "55100000-0000-0000-0000-000000000001")!,
      text: "我拿巧克力逗他玩，他眼睛直勾勾看着我。",
      createdAt: fixtureDate(year: 2024, month: 3, day: 17, hour: 19),
      kind: .journal,
      title: nil,
      tags: ["第一次"],
      mediaURLs: [
        URL(string: "shiguang-fixture://moment-chocolate")!,
        URL(string: "shiguang-fixture://moment-smile")!,
      ],
      duration: 42,
      source: "爸爸"
    ),
    GrowthRecord(
      id: UUID(uuidString: "55100000-0000-0000-0000-000000000002")!,
      text: "妈妈上传了三张照片",
      createdAt: fixtureDate(year: 2024, month: 3, day: 17, hour: 12),
      kind: .photo,
      title: nil,
      mediaURLs: [
        URL(string: "shiguang-fixture://moment-smile")!,
        URL(string: "shiguang-fixture://moment-hat")!,
        URL(string: "shiguang-fixture://moment-chocolate")!,
      ],
      source: "妈妈"
    ),
    GrowthRecord(
      id: UUID(uuidString: "55100000-0000-0000-0000-000000000003")!,
      text: "咕噜咕噜咕噜，咿呀咿呀……宝宝在说什么呀？",
      createdAt: fixtureDate(year: 2024, month: 2, day: 13, hour: 10),
      kind: .audio,
      title: "咿呀初语 宝宝的专属旋律",
      duration: 168,
      source: "妈妈"
    ),
    GrowthRecord(
      id: UUID(uuidString: "55100000-0000-0000-0000-000000000004")!,
      text: "亲妈滤镜",
      createdAt: fixtureDate(year: 2024, month: 1, day: 30, hour: 18),
      kind: .journal,
      title: nil,
      mediaURLs: [
        URL(string: "shiguang-fixture://moment-hat")!
      ],
      source: "妈妈"
    ),
  ]

  private static func fixtureDate(
    year: Int,
    month: Int,
    day: Int,
    hour: Int
  ) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    return calendar.date(
      from: DateComponents(
        year: year,
        month: month,
        day: day,
        hour: hour
      )
    )!
  }

  private static func sorted(_ records: [GrowthRecord]) -> [GrowthRecord] {
    records.sorted { lhs, rhs in
      if lhs.createdAt != rhs.createdAt {
        return lhs.createdAt > rhs.createdAt
      }
      return lhs.id.uuidString < rhs.id.uuidString
    }
  }
}
