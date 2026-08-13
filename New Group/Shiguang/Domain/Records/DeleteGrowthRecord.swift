import Foundation

struct DeleteGrowthRecordOutcome: Equatable, Sendable {
  let deletedRecord: GrowthRecord
  let mediaCleanupFailures: [URL]
}

struct DeleteGrowthRecord: Sendable {
  typealias OwnsMedia = @Sendable (URL) -> Bool
  typealias RemoveMedia = @Sendable ([URL]) -> [URL]

  private let repository: any GrowthRecordRepository
  private let ownsMedia: OwnsMedia
  private let removeMedia: RemoveMedia

  init(repository: any GrowthRecordRepository) {
    let mediaStorage = RecordMediaStorage()
    self.init(
      repository: repository,
      ownsMedia: { mediaStorage.owns(url: $0) },
      removeMedia: { mediaStorage.remove(urls: $0) }
    )
  }

  init(
    repository: any GrowthRecordRepository,
    ownsMedia: @escaping OwnsMedia,
    removeMedia: @escaping RemoveMedia
  ) {
    self.repository = repository
    self.ownsMedia = ownsMedia
    self.removeMedia = removeMedia
  }

  func execute(id: UUID) async throws -> DeleteGrowthRecordOutcome {
    let result = try await repository.deleteAndFinalize(id: id) { deletion in
      let retainedMedia = Set(
        deletion.remainingRecords.flatMap(Self.attachmentURLs)
      )
      let removableMedia = Self.attachmentURLs(for: deletion.deletedRecord)
        .reduce(into: [URL]()) { urls, url in
        guard ownsMedia(url), !retainedMedia.contains(url), !urls.contains(url) else {
          return
        }
        urls.append(url)
      }
      return removeMedia(removableMedia)
    }
    return DeleteGrowthRecordOutcome(
      deletedRecord: result.deletion.deletedRecord,
      mediaCleanupFailures: result.finalizerFailures
    )
  }

  private static func attachmentURLs(for record: GrowthRecord) -> [URL] {
    record.mediaURLs + [record.thumbnailURL].compactMap { $0 }
  }
}
