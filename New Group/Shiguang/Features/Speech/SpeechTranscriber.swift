import AVFAudio
import Combine
import Speech

@MainActor
final class SpeechTranscriber: ObservableObject {
  @Published private(set) var transcript = ""
  @Published private(set) var isListening = false
  @Published private(set) var message: String?

  private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
  private let audioEngine = AVAudioEngine()
  private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
  private var recognitionTask: SFSpeechRecognitionTask?
  private var hasInstalledTap = false

  func toggle() {
    isListening ? stop() : start()
  }

  func start() {
    guard !isListening else { return }
    requestStart()
  }

  func stop() {
    finishRecognition(message: transcript.isEmpty ? nil : "语音已转成文字")
  }

  private func requestStart() {
    transcript = ""
    message = nil

    if ProcessInfo.processInfo.arguments.contains("-direct-ai-voice-fixture") {
      transcript = "今天第一次叫妈妈"
      isListening = true
      message = "正在听写…"
      return
    }
    if ProcessInfo.processInfo.arguments.contains("-speech-transcription-fixture") {
      transcript = "今天第一次叫妈妈"
      message = "语音已转成文字"
      return
    }

    guard recognizer?.isAvailable == true else {
      message = "当前无法使用语音识别，请稍后再试。"
      return
    }

    SFSpeechRecognizer.requestAuthorization { [weak self] status in
      Task { @MainActor in
        guard let self else { return }
        guard status == .authorized else {
          self.message = "没有语音识别权限，请在系统设置中允许访问。"
          return
        }
        AVAudioApplication.requestRecordPermission { [weak self] granted in
          Task { @MainActor in
            guard let self else { return }
            guard granted else {
              self.message = "没有麦克风权限，请在系统设置中允许访问。"
              return
            }
            self.beginRecognition()
          }
        }
      }
    }
  }

  private func beginRecognition() {
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.record, mode: .measurement, options: .duckOthers)
      try session.setActive(true, options: .notifyOthersOnDeactivation)

      let request = SFSpeechAudioBufferRecognitionRequest()
      request.shouldReportPartialResults = true
      recognitionRequest = request

      let inputNode = audioEngine.inputNode
      let format = inputNode.outputFormat(forBus: 0)
      inputNode.installTap(onBus: 0, bufferSize: 1_024, format: format) {
        [weak request] buffer, _ in
        request?.append(buffer)
      }
      hasInstalledTap = true

      audioEngine.prepare()
      try audioEngine.start()
      isListening = true
      message = "正在听写…"

      recognitionTask = recognizer?.recognitionTask(with: request) {
        [weak self] result, error in
        Task { @MainActor in
          guard let self else { return }
          if let result {
            self.transcript = result.bestTranscription.formattedString
          }
          if error != nil || result?.isFinal == true {
            self.finishRecognition(
              message: error == nil ? "语音已转成文字" : "语音识别中断，请重试。"
            )
          }
        }
      }
    } catch {
      finishRecognition(message: "无法开始语音识别，请重试。")
    }
  }

  private func finishRecognition(message: String?) {
    if audioEngine.isRunning {
      audioEngine.stop()
    }
    if hasInstalledTap {
      audioEngine.inputNode.removeTap(onBus: 0)
      hasInstalledTap = false
    }
    recognitionRequest?.endAudio()
    recognitionRequest = nil
    recognitionTask?.cancel()
    recognitionTask = nil
    isListening = false
    self.message = message
    try? AVAudioSession.sharedInstance().setActive(
      false,
      options: .notifyOthersOnDeactivation
    )
  }

}
