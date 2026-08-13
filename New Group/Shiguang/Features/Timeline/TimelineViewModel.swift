import Foundation

@MainActor
final class TimelineViewModel: ObservableObject {
  enum PresentationError: Equatable {
    case loadFailed
    case saveFailed
    case deleteFailed
    case mediaCleanupFailed
  }

  @Published private(set) var records: [GrowthRecord] = []
  @Published private(set) var isSubmitting = false
  @Published private(set) var error: PresentationError?
  @Published var isComposerPresented = false

  private let repository: any GrowthRecordRepository
  private let createRecord: CreateTextGrowthRecord
  private let createJournal: CreateJournalGrowthRecord
  private let createMedia: CreateMediaGrowthRecord
  private let deleteRecord: DeleteGrowthRecord
  private var automaticReviewPeriodsInFlight: Set<String> = []

  init(
    repository: any GrowthRecordRepository,
    createRecord: CreateTextGrowthRecord,
    deleteRecord: DeleteGrowthRecord? = nil
  ) {
    self.repository = repository
    self.createRecord = createRecord
    self.createJournal = CreateJournalGrowthRecord(repository: repository)
    self.createMedia = CreateMediaGrowthRecord(repository: repository)
    self.deleteRecord = deleteRecord ?? DeleteGrowthRecord(repository: repository)
  }

  func load() async {
    do {
      records = try await repository.fetchTimeline()
      error = nil
    } catch is CancellationError {
      return
    } catch {
      self.error = .loadFailed
    }
  }

  func submit(text: String) async -> Bool {
    guard !isSubmitting else {
      return false
    }

    isSubmitting = true
    error = nil
    defer {
      isSubmitting = false
    }

    do {
      let record = try await createRecord.execute(text: text)
      records = [record] + records.filter { $0.id != record.id }
      return true
    } catch is CancellationError {
      return false
    } catch {
      self.error = .saveFailed
      return false
    }
  }

  func add(_ record: GrowthRecord) async -> Bool {
    guard !isSubmitting else {
      return false
    }

    isSubmitting = true
    error = nil
    defer { isSubmitting = false }

    do {
      try await repository.insert(record)
      records = [record] + records.filter { $0.id != record.id }
      return true
    } catch is CancellationError {
      return false
    } catch {
      self.error = .saveFailed
      return false
    }
  }

  func submitJournal(
    title: String,
    text: String,
    mediaURLs: [URL],
    source: String,
    visibility: String,
    childName: String,
    tags: [String] = []
  ) async -> Bool {
    await performInsert {
      try await self.createJournal.execute(
        title: title,
        text: text,
        mediaURLs: mediaURLs,
        source: source,
        visibility: visibility,
        childName: childName,
        tags: tags
      )
    }
  }

  func addMedia(items: [StoredRecordMedia], source: String) async -> Bool {
    await performInsert {
      try await self.createMedia.execute(items: items, source: source)
    }
  }

  func clearError() {
    error = nil
  }

  func generateAutomaticReviewIfNeeded(
    using aiClient: AnyNoteAIClient,
    now: Date = Date()
  ) async {
    guard !isSubmitting else { return }
    let completed = Set(
      records.flatMap(\.tags).compactMap { tag in
        tag.hasPrefix("AI自动回顾:") ? String(tag.dropFirst("AI自动回顾:".count)) : nil
      }
    )
    guard let period = AutomaticReviewPlanner()
      .dueMonthlyReviews(records: records, completedPeriodKeys: completed, now: now)
      .last else { return }
    guard automaticReviewPeriodsInFlight.insert(period.key).inserted else { return }
    defer { automaticReviewPeriodsInFlight.remove(period.key) }

    let sourceText = period.records.map { record in
      let title = record.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
      return title.isEmpty ? record.text : "\(title)\n\(record.text)"
    }
    .joined(separator: "\n\n")
    .prefix(NoteAIRequest.maximumInputCharacters)

    do {
      let suggestion = try await aiClient.complete(
        try NoteAIRequest.validated(
          operation: .monthlyReview,
          context: NoteAIContext(title: "月度自动回顾", body: String(sourceText))
        )
      )
      guard !records.contains(where: {
        $0.tags.contains("AI自动回顾:\(period.key)")
      }) else { return }
      let record = GrowthRecord(
        id: UUID(),
        text: suggestion.body,
        createdAt: now,
        kind: .journal,
        title: suggestion.title,
        tags: ["AI自动回顾", "AI自动回顾:\(period.key)"],
        source: "DeepSeek V4 Flash",
        visibility: "仅家人可见"
      )
      _ = await add(record)
    } catch {
      // Automatic review is optional. Keep the timeline usable and retry next launch.
    }
  }

  func delete(id: UUID) async -> Bool {
    guard !isSubmitting else {
      return false
    }

    isSubmitting = true
    error = nil
    defer { isSubmitting = false }

    do {
      let outcome = try await deleteRecord.execute(id: id)
      records = records.filter { $0.id != outcome.deletedRecord.id }
      if !outcome.mediaCleanupFailures.isEmpty {
        error = .mediaCleanupFailed
      }
      return true
    } catch is CancellationError {
      return false
    } catch {
      self.error = .deleteFailed
      return false
    }
  }

  private func performInsert(
    _ operation: () async throws -> GrowthRecord
  ) async -> Bool {
    guard !isSubmitting else {
      return false
    }

    isSubmitting = true
    error = nil
    defer { isSubmitting = false }

    do {
      let record = try await operation()
      records = [record] + records.filter { $0.id != record.id }
      return true
    } catch is CancellationError {
      return false
    } catch {
      self.error = .saveFailed
      return false
    }
  }
}
