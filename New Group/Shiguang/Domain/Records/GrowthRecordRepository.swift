import Foundation

protocol GrowthRecordRepository: Sendable {
  func insert(_ record: GrowthRecord) async throws
  func update(_ record: GrowthRecord) async throws
  func delete(id: UUID) async throws
  func deleteAndReturnState(id: UUID) async throws -> GrowthRecordDeletion
  func deleteAndFinalize(
    id: UUID,
    finalizer: @Sendable (GrowthRecordDeletion) -> [URL]
  ) async throws -> GrowthRecordDeletionResult
  func fetchTimeline() async throws -> [GrowthRecord]
}

struct GrowthRecordDeletion: Equatable, Sendable {
  let deletedRecord: GrowthRecord
  let remainingRecords: [GrowthRecord]
}

struct GrowthRecordDeletionResult: Equatable, Sendable {
  let deletion: GrowthRecordDeletion
  let finalizerFailures: [URL]
}

extension GrowthRecordRepository {
  func update(_ record: GrowthRecord) async throws {
    throw GrowthRecordRepositoryError.operationUnsupported
  }

  func delete(id: UUID) async throws {
    throw GrowthRecordRepositoryError.operationUnsupported
  }

  func delete(_ id: UUID) async throws {
    try await delete(id: id)
  }

  func deleteAndReturnState(id: UUID) async throws -> GrowthRecordDeletion {
    let records = try await fetchTimeline()
    guard let deletedRecord = records.first(where: { $0.id == id }) else {
      throw GrowthRecordRepositoryError.recordNotFound
    }
    try await delete(id: id)
    return GrowthRecordDeletion(
      deletedRecord: deletedRecord,
      remainingRecords: records.filter { $0.id != id }
    )
  }


  func deleteAndFinalize(
    id: UUID,
    finalizer: @Sendable (GrowthRecordDeletion) -> [URL]
  ) async throws -> GrowthRecordDeletionResult {
    let deletion = try await deleteAndReturnState(id: id)
    return GrowthRecordDeletionResult(
      deletion: deletion,
      finalizerFailures: finalizer(deletion)
    )
  }
}

enum GrowthRecordRepositoryError: Error, Equatable {
  case duplicateID
  case recordNotFound
  case operationUnsupported
  case persistenceUnavailable
}
