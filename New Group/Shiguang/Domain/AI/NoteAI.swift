import Foundation

enum NoteAIOperation: String, Codable, CaseIterable, Sendable {
  case generate = "generate_note"
  case organize = "organize_note"
  case polish = "polish_note"
  case anniversaryReview = "anniversary_review"
  case monthlyReview = "monthly_review"
  case yearlyReview = "yearly_review"
}

struct NoteAIContext: Codable, Equatable, Sendable {
  let title: String
  let body: String
  let tags: [String]
  let childName: String?

  init(
    title: String,
    body: String,
    tags: [String] = [],
    childName: String? = nil
  ) {
    self.title = title
    self.body = body
    self.tags = tags
    self.childName = childName
  }
}

struct NoteAIRequest: Codable, Equatable, Sendable {
  static let maximumInputCharacters = 12_000

  let operation: NoteAIOperation
  let context: NoteAIContext

  init(operation: NoteAIOperation, context: NoteAIContext) {
    self.operation = operation
    self.context = context
  }

  static func validated(
    operation: NoteAIOperation,
    context: NoteAIContext
  ) throws -> Self {
    guard context.title.count + context.body.count <= maximumInputCharacters else {
      throw NoteAIError.inputTooLong
    }
    guard operation == .generate || !context.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw NoteAIError.emptyInput
    }
    return Self(operation: operation, context: context)
  }
}

struct NoteAISuggestion: Codable, Equatable, Sendable {
  let title: String
  let body: String
}

struct NoteAISuggestionDraft: Equatable, Sendable {
  private(set) var currentTitle: String
  private(set) var currentBody: String
  private(set) var suggestion: NoteAISuggestion?

  init(originalTitle: String, originalBody: String) {
    currentTitle = originalTitle
    currentBody = originalBody
  }

  mutating func preview(_ suggestion: NoteAISuggestion) {
    self.suggestion = suggestion
  }

  mutating func acceptSuggestion() {
    guard let suggestion else { return }
    currentTitle = suggestion.title
    currentBody = suggestion.body
    self.suggestion = nil
  }

  mutating func discardSuggestion() {
    suggestion = nil
  }
}

protocol NoteAIClient: Sendable {
  func complete(_ request: NoteAIRequest) async throws -> NoteAISuggestion
}

struct AnyNoteAIClient: NoteAIClient, Sendable {
  private let completion: @Sendable (NoteAIRequest) async throws -> NoteAISuggestion

  init<Client: NoteAIClient>(_ client: Client) {
    completion = { request in
      try await client.complete(request)
    }
  }

  func complete(_ request: NoteAIRequest) async throws -> NoteAISuggestion {
    try await completion(request)
  }
}

enum NoteAIError: Error, Equatable, Sendable {
  case unavailable
  case invalidEndpoint
  case unauthorized
  case rateLimited
  case inputTooLong
  case emptyInput
  case invalidResponse
  case serviceUnavailable
}

struct UnavailableNoteAIClient: NoteAIClient {
  func complete(_ request: NoteAIRequest) async throws -> NoteAISuggestion {
    throw NoteAIError.unavailable
  }
}

struct FixtureNoteAIClient: NoteAIClient {
  func complete(_ request: NoteAIRequest) async throws -> NoteAISuggestion {
    let title = request.context.title.isEmpty ? "AI 生成的成长笔记" : request.context.title
    let prefix: String = switch request.operation {
    case .generate: "生成"
    case .organize: "整理"
    case .polish: "润色"
    case .anniversaryReview: "周年回顾"
    case .monthlyReview: "月度回顾"
    case .yearlyReview: "年度回顾"
    }
    return NoteAISuggestion(
      title: title,
      body: "\(prefix)：\(request.context.body)"
    )
  }
}
