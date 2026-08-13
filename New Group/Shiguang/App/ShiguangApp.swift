import SwiftUI

@main
struct ShiguangApp: App {
  @StateObject private var timelineViewModel: TimelineViewModel
  private let startsInTimeline: Bool
  private let aiClient: AnyNoteAIClient

  init() {
    let arguments = ProcessInfo.processInfo.arguments
    let fileManager = FileManager.default
    let baseURL =
      fileManager.urls(
        for: .applicationSupportDirectory,
        in: .userDomainMask
      ).first ?? fileManager.temporaryDirectory
    let fileURL =
      baseURL
      .appending(path: "Shiguang", directoryHint: .isDirectory)
      .appending(path: "growth-records.json")
    #if DEBUG
      if arguments.contains("-ui-testing") && arguments.contains("-reset-store") {
        do {
          if fileManager.fileExists(atPath: fileURL.path) {
            try fileManager.removeItem(at: fileURL)
          }
        } catch {
          assertionFailure("Unable to reset the UI test store: \(error)")
        }
      }
    #endif
    #if DEBUG
      let isUITesting = arguments.contains("-ui-testing")
      let fixtureName = arguments.value(after: "-fixture")
    #else
      let isUITesting = false
      let fixtureName: String? = nil
    #endif
    let repository: any GrowthRecordRepository =
      fixtureName == "timeline-default"
      ? TimelineFixtureRepository.timelineDefault
      : FileGrowthRecordRepository(fileURL: fileURL)
    let createRecord = CreateTextGrowthRecord(repository: repository)
    #if DEBUG
      let deleteRecord = isUITesting
        && arguments.contains("-simulate-media-cleanup-failure")
        ? DeleteGrowthRecord(
          repository: repository,
          ownsMedia: { _ in true },
          removeMedia: { _ in
            [URL(fileURLWithPath: "/forced-media-cleanup-failure")]
          }
        )
        : nil
    #else
      let deleteRecord: DeleteGrowthRecord? = nil
    #endif
    startsInTimeline = isUITesting && !arguments.contains("-show-login")
    aiClient = Self.makeAIClient(arguments: arguments)
    _timelineViewModel = StateObject(
      wrappedValue: TimelineViewModel(
        repository: repository,
        createRecord: createRecord,
        deleteRecord: deleteRecord
      )
    )
  }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            AITestView()
            #else
            TimelineView(
                viewModel: timelineViewModel
            )
            #endif
        }
    }

  private static func makeAIClient(arguments: [String]) -> AnyNoteAIClient {
    #if DEBUG
      if arguments.contains("-deepseek-fixture") {
        return AnyNoteAIClient(FixtureNoteAIClient())
      }
    #endif

    let environment = ProcessInfo.processInfo.environment
    guard let endpointValue = environment["AI_PROXY_BASE_URL"],
          let endpoint = URL(string: endpointValue),
          let token = environment["AI_PROXY_SESSION_TOKEN"],
          !token.isEmpty else {
      return AnyNoteAIClient(UnavailableNoteAIClient())
    }
    return AnyNoteAIClient(
      DeepSeekProxyClient(endpoint: endpoint) { token }
    )
  }
}

private extension Array where Element == String {
  func value(after argument: String) -> String? {
    guard let index = firstIndex(of: argument) else {
      return nil
    }
    let valueIndex = index + 1
    return indices.contains(valueIndex) ? self[valueIndex] : nil
  }
}
