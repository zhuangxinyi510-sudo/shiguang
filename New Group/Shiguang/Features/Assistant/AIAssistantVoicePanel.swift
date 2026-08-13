import SwiftUI

// Hallmark · component: AI voice panel · genre: playful · theme: Shiguang Warm
// states: default · listening · transcript · unavailable · closing
// Hallmark · pre-emit critique: P4 H4 E4 S5 R5 V4
struct AIAssistantVoicePanel: View {
  private enum Layout {
    static let maximumWidth: CGFloat = 328
  }

  let aiClient: AnyNoteAIClient
  let onGenerated: (NoteAISuggestion) -> Void
  let onClose: () -> Void

  @StateObject private var transcriber = SpeechTranscriber()
  @State private var isGenerating = false
  @State private var message: String?
  @State private var generationTask: Task<Void, Never>?
  @State private var isAIConsentPresented = false
  @AppStorage("ai.notePrivacyConsent.v1") private var hasAIPrivacyConsent = false

  init(
    aiClient: AnyNoteAIClient = AnyNoteAIClient(UnavailableNoteAIClient()),
    onGenerated: @escaping (NoteAISuggestion) -> Void = { _ in },
    onClose: @escaping () -> Void
  ) {
    self.aiClient = aiClient
    self.onGenerated = onGenerated
    self.onClose = onClose
  }

  var body: some View {
    VStack(spacing: ShiguangTheme.Spacing.sm) {
      HStack {
        VStack(alignment: .leading, spacing: 2) {
          Text("AI 语音对话")
            .font(ShiguangTheme.Typography.sectionTitle)
            .foregroundStyle(ShiguangTheme.Warm.ink)
          Text("用 DeepSeek V4 Flash 生成笔记")
            .font(ShiguangTheme.Typography.caption)
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        }

        Spacer()

        Button {
          transcriber.stop()
          onClose()
        } label: {
          Image(systemName: "xmark")
            .font(.system(size: 12, weight: .semibold))
            .frame(
              width: ShiguangTheme.Size.minimumTap,
              height: ShiguangTheme.Size.minimumTap
            )
        }
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .accessibilityLabel("关闭 AI 语音窗口")
        .accessibilityIdentifier("aiAssistant.voice.close")
      }

      Text(
        transcriber.transcript.isEmpty
          ? "轻点麦克风开始说话"
          : transcriber.transcript
      )
      .font(ShiguangTheme.Typography.body)
      .foregroundStyle(
        transcriber.transcript.isEmpty
          ? ShiguangTheme.Warm.secondaryInk
          : ShiguangTheme.Warm.ink
      )
      .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
      .lineLimit(3)
      .accessibilityIdentifier("aiAssistant.voice.transcript")

      HStack {
        Text(message ?? transcriber.message ?? (transcriber.isListening ? "正在聆听…" : "语音输入"))
          .font(ShiguangTheme.Typography.caption)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)

        Spacer()

        Button {
          transcriber.toggle()
        } label: {
          Image(systemName: transcriber.isListening ? "stop.fill" : "mic.fill")
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(ShiguangTheme.Brand.onChromatic)
            .frame(width: 52, height: 52)
            .background(
              transcriber.isListening
                ? ShiguangTheme.Brand.destructive
                : ShiguangTheme.Brand.violet
            )
            .clipShape(Circle())
        }
        .accessibilityLabel(transcriber.isListening ? "停止语音输入" : "开始语音输入")
        .accessibilityIdentifier("aiAssistant.voice.toggle")
      }

      Button {
        if hasAIPrivacyConsent {
          generateNote()
        } else {
          isAIConsentPresented = true
        }
      } label: {
        Group {
          if isGenerating {
            ProgressView()
          } else {
            Label("生成笔记", systemImage: "sparkles")
          }
        }
        .font(ShiguangTheme.Typography.bodyEmphasized)
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .frame(maxWidth: .infinity, minHeight: ShiguangTheme.Size.minimumTap)
        .background(ShiguangTheme.Warm.accent)
        .clipShape(Capsule())
      }
      .disabled(transcriber.transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isGenerating)
      .opacity(transcriber.transcript.isEmpty ? 0.55 : 1)
      .accessibilityIdentifier("aiAssistant.generateNote")
    }
    .padding(.horizontal, ShiguangTheme.Spacing.md)
    .padding(.vertical, ShiguangTheme.Spacing.sm)
    .frame(maxWidth: Layout.maximumWidth)
    .background(.ultraThinMaterial)
    .background(ShiguangTheme.Warm.canvasRaised.opacity(0.86))
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: 24, style: .continuous)
        .stroke(ShiguangTheme.Warm.accentSoft, lineWidth: 1)
    }
    .shadow(color: ShiguangTheme.Warm.shadow, radius: 18, y: 8)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("aiAssistant.voicePanel")
    .onDisappear {
      transcriber.stop()
      generationTask?.cancel()
    }
    .alert("使用 AI 生成笔记", isPresented: $isAIConsentPresented) {
      Button("取消", role: .cancel) {}
      Button("同意并继续") {
        hasAIPrivacyConsent = true
        generateNote()
      }
    } message: {
      Text("只会发送你确认后的语音转文字内容，不会发送音频、照片、手机号或完整时光轴。")
    }
  }

  private func generateNote() {
    transcriber.stop()
    message = nil
    isGenerating = true
    let transcript = transcriber.transcript
    generationTask?.cancel()
    generationTask = Task {
      do {
        let request = try NoteAIRequest.validated(
          operation: .generate,
          context: NoteAIContext(title: "", body: transcript)
        )
        let suggestion = try await aiClient.complete(request)
        guard !Task.isCancelled else { return }
        await MainActor.run {
          isGenerating = false
          onGenerated(suggestion)
        }
      } catch is CancellationError {
        await MainActor.run { isGenerating = false }
      } catch {
        await MainActor.run {
          isGenerating = false
          message = errorMessage(error)
        }
      }
    }
  }

  private func errorMessage(_ error: Error) -> String {
    switch error as? NoteAIError {
    case .unavailable: "AI 安全代理尚未配置"
    case .unauthorized: "AI 登录已失效"
    case .rateLimited: "今天的 AI 次数已用完"
    default: "生成失败，语音文字仍保留"
    }
  }
}
