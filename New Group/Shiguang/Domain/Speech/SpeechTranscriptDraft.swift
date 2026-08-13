import Foundation

struct SpeechTranscriptDraft: Sendable {
  private let existingText: String

  init(existingText: String) {
    self.existingText = existingText
  }

  func renderedText(transcript: String) -> String {
    guard !existingText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      return transcript
    }
    guard !transcript.isEmpty else {
      return existingText
    }
    let separator = existingText.hasSuffix("\n") ? "" : "\n"
    return existingText + separator + transcript
  }
}

