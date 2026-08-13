import Foundation

struct CreateJournalGrowthRecord: Sendable {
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

  func execute(
    title: String,
    text: String,
    mediaURLs: [URL],
    source: String,
    visibility: String,
    childName: String,
    tags: [String] = []
  ) async throws -> GrowthRecord {
    let normalizedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
    let normalizedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !normalizedTitle.isEmpty || !normalizedText.isEmpty || !mediaURLs.isEmpty else {
      throw GrowthRecordValidationError.emptyContent
    }
    let normalizedTags = tags
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !$0.isEmpty }
      .reduce([String]()) { result, tag in
        result.contains(tag) ? result : result + [tag]
      }

    let record = GrowthRecord(
      id: makeID(),
      text: normalizedText,
      createdAt: now(),
      kind: .journal,
      metadata: GrowthRecordMetadata(
        title: normalizedTitle.isEmpty ? nil : normalizedTitle,
        tags: normalizedTags,
        mediaURLs: mediaURLs,
        source: source,
        visibility: visibility,
        childName: childName
      )
    )
    try await repository.insert(record)
    return record
  }
}
