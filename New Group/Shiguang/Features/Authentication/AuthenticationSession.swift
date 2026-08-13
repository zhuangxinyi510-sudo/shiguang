import Foundation

struct AuthenticationSession: Equatable, Sendable {
  enum Method: Equatable, Sendable {
    case phoneNumber
  }

  let id: UUID
  let method: Method
  let phoneNumber: String
  let startedAt: Date
}
