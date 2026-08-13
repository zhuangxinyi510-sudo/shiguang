import Foundation

struct StoredRecordMedia: Equatable, Sendable {
  enum Kind: Sendable {
    case image
    case video
  }

  let url: URL
  let kind: Kind
}

struct CreateMediaGrowthRecord: Sendable {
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
    items: [StoredRecordMedia],
    source: String
  ) async throws -> GrowthRecord {
    guard !items.isEmpty else {
      throw GrowthRecordValidationError.emptyMedia
    }
    let kind: GrowthRecordKind = items.allSatisfy { $0.kind == .video } ? .video : .photo
    let record = GrowthRecord(
      id: makeID(),
      text: "",
      createdAt: now(),
      kind: kind,
      metadata: GrowthRecordMetadata(
        mediaURLs: items.map(\.url),
        source: source
      )
    )
    try await repository.insert(record)
    return record
  }
}
