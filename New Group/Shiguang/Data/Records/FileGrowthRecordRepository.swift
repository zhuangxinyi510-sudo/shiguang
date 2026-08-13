import Foundation

actor FileGrowthRecordRepository: GrowthRecordRepository {
  private let fileURL: URL

  init(fileURL: URL) {
    self.fileURL = fileURL
  }

  func insert(_ record: GrowthRecord) async throws {
    do {
      let records = try loadRecords()
      guard !records.contains(where: { $0.id == record.id }) else {
        throw GrowthRecordRepositoryError.duplicateID
      }
      let updatedRecords = Self.sorted(records + [record])
      try persist(updatedRecords)
    } catch let error as GrowthRecordRepositoryError {
      throw error
    } catch {
      throw GrowthRecordRepositoryError.persistenceUnavailable
    }
  }

  func fetchTimeline() async throws -> [GrowthRecord] {
    do {
      return Self.sorted(try loadRecords())
    } catch {
      throw GrowthRecordRepositoryError.persistenceUnavailable
    }
  }

  func update(_ record: GrowthRecord) async throws {
    do {
      let records = try loadRecords()
      guard records.contains(where: { $0.id == record.id }) else {
        throw GrowthRecordRepositoryError.recordNotFound
      }
      let updatedRecords = records.map { existingRecord in
        existingRecord.id == record.id ? record : existingRecord
      }
      try persist(Self.sorted(updatedRecords))
    } catch let error as GrowthRecordRepositoryError {
      throw error
    } catch {
      throw GrowthRecordRepositoryError.persistenceUnavailable
    }
  }

  func delete(id: UUID) async throws {
    _ = try await deleteAndReturnState(id: id)
  }

  func deleteAndReturnState(id: UUID) async throws -> GrowthRecordDeletion {
    do {
      return try performDeletion(id: id)
    } catch let error as GrowthRecordRepositoryError {
      throw error
    } catch {
      throw GrowthRecordRepositoryError.persistenceUnavailable
    }
  }

  func deleteAndFinalize(
    id: UUID,
    finalizer: @Sendable (GrowthRecordDeletion) -> [URL]
  ) async throws -> GrowthRecordDeletionResult {
    do {
      let deletion = try performDeletion(id: id)
      return GrowthRecordDeletionResult(
        deletion: deletion,
        finalizerFailures: finalizer(deletion)
      )
    } catch let error as GrowthRecordRepositoryError {
      throw error
    } catch {
      throw GrowthRecordRepositoryError.persistenceUnavailable
    }
  }

  private func performDeletion(id: UUID) throws -> GrowthRecordDeletion {
    let records = try loadRecords()
    guard let deletedRecord = records.first(where: { $0.id == id }) else {
      throw GrowthRecordRepositoryError.recordNotFound
    }
    let remainingRecords = Self.sorted(records.filter { $0.id != id })
    try persist(remainingRecords)
    return GrowthRecordDeletion(
      deletedRecord: deletedRecord,
      remainingRecords: remainingRecords
    )
  }

  private func loadRecords() throws -> [GrowthRecord] {
    guard FileManager.default.fileExists(atPath: fileURL.path) else {
      return []
    }
    let data = try Data(contentsOf: fileURL)
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .millisecondsSince1970
    return try decoder.decode([GrowthRecord].self, from: data)
  }

  private func persist(_ records: [GrowthRecord]) throws {
    try FileManager.default.createDirectory(
      at: fileURL.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .millisecondsSince1970
    let data = try encoder.encode(records)
    try data.write(
      to: fileURL,
      options: [.atomic, .completeFileProtection]
    )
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
