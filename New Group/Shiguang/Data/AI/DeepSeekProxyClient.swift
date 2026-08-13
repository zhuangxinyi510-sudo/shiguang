import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

protocol AIHTTPTransport: Sendable {
  func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

struct URLSessionAIHTTPTransport: AIHTTPTransport {
  func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
    let (data, response) = try await URLSession.shared.data(for: request)
    guard let httpResponse = response as? HTTPURLResponse else {
      throw NoteAIError.invalidResponse
    }
    return (data, httpResponse)
  }
}

struct DeepSeekProxyClient<Transport: AIHTTPTransport>: NoteAIClient, Sendable {
  private struct Envelope: Encodable {
    let action: NoteAIOperation
    let input: ProxyInput
    let clientRequestId: UUID
  }

  private struct ProxyInput: Encodable {
    let title: String
    let body: String
    let tags: [String]
  }

  private let endpoint: URL
  private let authorization: @Sendable () async -> String?
  private let transport: Transport

  init(
    endpoint: URL,
    authorization: @escaping @Sendable () async -> String?,
    transport: Transport
  ) {
    self.endpoint = endpoint
    self.authorization = authorization
    self.transport = transport
  }

  func complete(_ request: NoteAIRequest) async throws -> NoteAISuggestion {
    guard endpoint.scheme == "https" else { throw NoteAIError.invalidEndpoint }
    let validated = try NoteAIRequest.validated(
      operation: request.operation,
      context: request.context
    )
    guard let token = await authorization(), !token.isEmpty else {
      throw NoteAIError.unauthorized
    }

    var urlRequest = URLRequest(url: endpoint)
    urlRequest.httpMethod = "POST"
    urlRequest.timeoutInterval = 30
    urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
    urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    urlRequest.httpBody = try JSONEncoder().encode(
      Envelope(
        action: validated.operation,
        input: ProxyInput(
          title: validated.context.title,
          body: validated.context.body,
          tags: validated.context.tags
        ),
        clientRequestId: UUID()
      )
    )

    let (data, response) = try await transport.data(for: urlRequest)
    switch response.statusCode {
    case 200..<300:
      guard let suggestion = try? JSONDecoder().decode(NoteAISuggestion.self, from: data),
            !suggestion.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        throw NoteAIError.invalidResponse
      }
      return suggestion
    case 401, 403:
      throw NoteAIError.unauthorized
    case 429:
      throw NoteAIError.rateLimited
    default:
      throw NoteAIError.serviceUnavailable
    }
  }
}

extension DeepSeekProxyClient where Transport == URLSessionAIHTTPTransport {
  init(
    endpoint: URL,
    authorization: @escaping @Sendable () async -> String?
  ) {
    self.init(
      endpoint: endpoint,
      authorization: authorization,
      transport: URLSessionAIHTTPTransport()
    )
  }
}
