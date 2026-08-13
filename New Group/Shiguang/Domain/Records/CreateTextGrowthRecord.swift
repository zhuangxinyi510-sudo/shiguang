import Foundation

struct CreateTextGrowthRecord: Sendable {
  private let repository: any GrowthRecordRepository
  private let now: @Sendable () -> Date
  private let makeID: @Sendable () -> UUID

  init(
    repository: any GrowthRecordRepository,
    now: @escaping @Sendable () -> Date = Date.init,
    makeID: @escaping @Sendable () -> UUID = UUID.init
  ) {
    self.repository = repository
    self.now = now
    self.makeID = makeID
  }

  func execute(text: String) async throws -> GrowthRecord {
    let normalizedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !normalizedText.isEmpty else {
      throw GrowthRecordValidationError.emptyText
    }

    let record = GrowthRecord(
      id: makeID(),
      text: normalizedText,
      createdAt: now(),
      kind: .text
    )
    try await repository.insert(record)
    return record
  }
}
