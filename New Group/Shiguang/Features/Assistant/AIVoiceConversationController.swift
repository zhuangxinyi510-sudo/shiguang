import AVFAudio
import Combine
import Foundation

// Hallmark · component: direct AI voice control · genre: playful · theme: Shiguang Warm
// Hallmark · pre-emit critique: P5 H5 E5 S5 R5 V4
@MainActor
final class AIVoiceConversationController: NSObject, ObservableObject {
  enum State: Equatable {
    case idle
    case starting
    case listening
    case thinking
    case speaking
    case failed(String)
  }

  @Published private(set) var state: State = .idle

  private let aiClient: AnyNoteAIClient
  private let transcriber = SpeechTranscriber()
  private let synthesizer = AVSpeechSynthesizer()
  private var generationTask: Task<Void, Never>?
  private var cancellables: Set<AnyCancellable> = []
  private var hasStartedListening = false

  init(aiClient: AnyNoteAIClient) {
    self.aiClient = aiClient
    super.init()
    synthesizer.delegate = self
    observeTranscriber()
  }

  var buttonAccessibilityLabel: String {
    switch state {
    case .idle: "AI 对话"
    case .starting, .listening: "停止 AI 对话"
    case .thinking: "取消 AI 请求"
    case .speaking: "停止 AI 播报"
    case .failed: "重试 AI 对话"
    }
  }

  var buttonAccessibilityHint: String {
    switch state {
    case .idle: "点击后立即开始聆听"
    case .starting, .listening: "点击后结束本轮说话并发送给 AI"
    case .thinking: "AI 正在思考，点击可取消"
    case .speaking: "AI 正在语音回复，点击可停止"
    case .failed(let message): "\(message)，点击重试"
    }
  }

  var isListening: Bool {
    state == .starting || state == .listening
  }

  var isThinking: Bool {
    state == .thinking
  }

  var isSpeaking: Bool {
    state == .speaking
  }

  func toggle() {
    switch state {
    case .idle, .failed:
      startListening()
    case .starting, .listening:
      transcriber.stop()
    case .thinking:
      generationTask?.cancel()
      generationTask = nil
      state = .idle
    case .speaking:
      synthesizer.stopSpeaking(at: .immediate)
      state = .idle
    }
  }

  func stop() {
    generationTask?.cancel()
    generationTask = nil
    hasStartedListening = false
    transcriber.stop()
    synthesizer.stopSpeaking(at: .immediate)
    state = .idle
  }

  private func startListening() {
    generationTask?.cancel()
    synthesizer.stopSpeaking(at: .immediate)
    hasStartedListening = false
    state = .starting
    transcriber.start()
  }

  private func observeTranscriber() {
    transcriber.$isListening
      .removeDuplicates()
      .sink { [weak self] isListening in
        guard let self else { return }
        if isListening {
          self.hasStartedListening = true
          self.state = .listening
        } else if self.hasStartedListening {
          self.hasStartedListening = false
          self.submitTranscriptIfNeeded()
        }
      }
      .store(in: &cancellables)

    transcriber.$message
      .compactMap { $0 }
      .sink { [weak self] message in
        guard let self, self.state == .starting else { return }
        self.state = .failed(message)
      }
      .store(in: &cancellables)
  }

  private func submitTranscriptIfNeeded() {
    let transcript = transcriber.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !transcript.isEmpty else {
      state = .idle
      return
    }
    guard UserDefaults.standard.bool(forKey: "ai.notePrivacyConsent.v1") else {
      state = .failed("请先在写日记的 AI 辅助中同意隐私说明")
      return
    }

    state = .thinking
    generationTask?.cancel()
    generationTask = Task { [weak self] in
      guard let self else { return }
      do {
        let request = try NoteAIRequest.validated(
          operation: .generate,
          context: NoteAIContext(title: "", body: transcript)
        )
        let suggestion = try await aiClient.complete(request)
        guard !Task.isCancelled else { return }
        speak(suggestion.body)
      } catch is CancellationError {
        state = .idle
      } catch {
        state = .failed(errorMessage(error))
      }
    }
  }

  private func speak(_ response: String) {
    let text = response.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else {
      state = .failed("AI 暂时没有返回语音内容")
      return
    }
    let utterance = AVSpeechUtterance(string: text)
    utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
    utterance.rate = AVSpeechUtteranceDefaultSpeechRate
    state = .speaking
    synthesizer.speak(utterance)
  }

  private func errorMessage(_ error: Error) -> String {
    switch error as? NoteAIError {
    case .unavailable: "AI 服务尚未配置"
    case .unauthorized: "AI 登录已失效"
    case .rateLimited: "今天的 AI 次数已用完"
    default: "AI 对话暂时不可用"
    }
  }
}

extension AIVoiceConversationController: AVSpeechSynthesizerDelegate {
  nonisolated func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer,
    didFinish utterance: AVSpeechUtterance
  ) {
    Task { @MainActor [weak self] in
      self?.state = .idle
    }
  }

  nonisolated func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer,
    didCancel utterance: AVSpeechUtterance
  ) {
    Task { @MainActor [weak self] in
      guard self?.state == .speaking else { return }
      self?.state = .idle
    }
  }
}
