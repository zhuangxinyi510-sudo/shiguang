import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct TextRecordComposerView: View {
  @ObservedObject var viewModel: TimelineViewModel
  let aiClient: AnyNoteAIClient
  @Environment(\.dismiss) private var dismiss
  @Environment(\.undoManager) private var undoManager
  @State private var title: String
  @State private var text: String
  @State private var selectedPhotos: [PhotosPickerItem] = []
  @State private var visibility = "仅家人可见"
  @State private var selectedBaby = "小宝"
  @State private var tags: [String] = []
  @State private var composerNotice: String?
  @State private var isLoadingMedia = false
  @State private var speechDraft: SpeechTranscriptDraft?
  @State private var aiSuggestion: NoteAISuggestion?
  @State private var pendingAIOperation: NoteAIOperation?
  @State private var isAIConsentPresented = false
  @State private var isAILoading = false
  @State private var aiTask: Task<Void, Never>?
  @AppStorage("ai.notePrivacyConsent.v1") private var hasAIPrivacyConsent = false
  @StateObject private var speechTranscriber = SpeechTranscriber()
  @FocusState private var isEditorFocused: Bool
  private let mediaStorage = RecordMediaStorage()

  init(
    viewModel: TimelineViewModel,
    aiClient: AnyNoteAIClient = AnyNoteAIClient(UnavailableNoteAIClient()),
    initialTitle: String = "",
    initialText: String = "",
    initialTags: [String] = []
  ) {
    self.viewModel = viewModel
    self.aiClient = aiClient
    _title = State(initialValue: initialTitle)
    _text = State(initialValue: initialText)
    _tags = State(initialValue: initialTags)
  }

  var body: some View {
    ZStack {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()

      VStack(spacing: 0) {
        editorTopBar
        Divider().overlay(ShiguangTheme.Warm.rule)
        writingArea
        metadataRows
        toolDock
      }

      if let aiSuggestion {
        AIRewritePreviewView(
          suggestion: aiSuggestion,
          onApply: applyAISuggestion,
          onDiscard: { self.aiSuggestion = nil }
        )
        .padding(.horizontal, ShiguangTheme.Spacing.page)
        .padding(.bottom, 84)
        .frame(maxHeight: .infinity, alignment: .bottom)
        .transition(.move(edge: .bottom).combined(with: .opacity))
      }
    }
    .alert(
      "暂时没有保存成功",
      isPresented: Binding(
        get: { viewModel.error == .saveFailed },
        set: { isPresented in
          if !isPresented {
            viewModel.clearError()
          }
        }
      )
    ) {
      Button("知道了", role: .cancel) {}
    } message: {
      Text("内容还在这里，请稍后重试。")
    }
    .onAppear {
      isEditorFocused = true
    }
    .onChange(of: speechTranscriber.transcript) { _, transcript in
      guard let speechDraft else { return }
      text = speechDraft.renderedText(transcript: transcript)
    }
    .onDisappear {
      speechTranscriber.stop()
      aiTask?.cancel()
    }
    .alert("使用 AI 处理笔记", isPresented: $isAIConsentPresented) {
      Button("取消", role: .cancel) { pendingAIOperation = nil }
      Button("同意并继续") {
        hasAIPrivacyConsent = true
        if let operation = pendingAIOperation {
          runAI(operation)
        }
      }
    } message: {
      Text("只会发送当前标题和正文到你的 AI 服务，不会发送照片、录音、手机号或整条时光轴。生成内容会先预览，由你确认后才应用。")
    }
    .interactiveDismissDisabled(isLoadingMedia || viewModel.isSubmitting)
  }

  private var editorTopBar: some View {
    ZStack {
      HStack {
        Button("取消") {
          dismiss()
        }
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .disabled(isLoadingMedia || viewModel.isSubmitting)

        Spacer()

        HStack(spacing: 4) {
          editorActionButton(systemImage: "arrow.uturn.backward") {
            undoManager?.undo()
          }
          editorActionButton(systemImage: "arrow.uturn.forward") {
            undoManager?.redo()
          }
        }

        Button {
          publish()
        } label: {
          Group {
            if viewModel.isSubmitting || isLoadingMedia {
              ProgressView()
            } else {
              Text("发布")
            }
          }
          .font(ShiguangTheme.Typography.bodyEmphasized)
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .frame(minWidth: 58, minHeight: 38)
          .background(ShiguangTheme.Warm.accent)
          .clipShape(Capsule())
        }
        .disabled(!canPublish || viewModel.isSubmitting || isLoadingMedia)
        .opacity(canPublish ? 1 : 0.55)
        .accessibilityIdentifier("textEditor.publishButton")
      }

      Text("写日记")
        .font(ShiguangTheme.Typography.navigationTitle)
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .allowsHitTesting(false)
    }
    .padding(.horizontal, ShiguangTheme.Spacing.md)
    .frame(height: ShiguangTheme.Size.topBar)
  }

  private var writingArea: some View {
    VStack(spacing: 0) {
      TextField("添加标题", text: $title)
        .font(.system(size: 20, weight: .semibold))
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .padding(.horizontal, ShiguangTheme.Spacing.page)
        .padding(.top, ShiguangTheme.Spacing.lg)
        .padding(.bottom, ShiguangTheme.Spacing.sm)
        .accessibilityIdentifier("textEditor.title")

      ZStack(alignment: .topLeading) {
        if text.isEmpty {
          Text("记录这一刻的故事……")
            .font(ShiguangTheme.Typography.body)
            .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .allowsHitTesting(false)
        }

        TextEditor(text: $text)
          .font(ShiguangTheme.Typography.body)
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .padding(.horizontal, ShiguangTheme.Spacing.md)
          .scrollContentBackground(.hidden)
          .background(.clear)
          .focused($isEditorFocused)
          .accessibilityLabel("成长记录内容")
          .accessibilityIdentifier("textEditor.body")
      }

      if !selectedPhotos.isEmpty {
        HStack(spacing: ShiguangTheme.Spacing.xs) {
          Image(systemName: "photo.on.rectangle.angled")
          Text("已选择 \(selectedPhotos.count) 项媒体")
          Spacer()
          Button("移除") {
            selectedPhotos = []
          }
        }
        .font(ShiguangTheme.Typography.callout)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .padding(.horizontal, ShiguangTheme.Spacing.page)
        .padding(.vertical, ShiguangTheme.Spacing.sm)
      }
    }
    .frame(maxHeight: .infinity)
  }

  private var metadataRows: some View {
    VStack(spacing: 0) {
      Menu {
        Button("仅自己可见") { visibility = "仅自己可见" }
        Button("仅家人可见") { visibility = "仅家人可见" }
      } label: {
        metadataRow(
          icon: "lock",
          title: "可见范围",
          value: visibility
        )
      }

      Divider().overlay(ShiguangTheme.Warm.rule)

      Menu {
        Button {
          if tags.contains("第一次") {
            tags = tags.filter { $0 != "第一次" }
          } else {
            tags = tags + ["第一次"]
          }
        } label: {
          Label(
            "第一次",
            systemImage: tags.contains("第一次") ? "checkmark" : "tag"
          )
        }
      } label: {
        metadataRow(
          icon: "tag",
          title: "标签",
          value: GrowthRecordTag.userVisible(tags).first ?? "未选择"
        )
      }
      .accessibilityIdentifier("textEditor.tags")

      Divider().overlay(ShiguangTheme.Warm.rule)

      Menu {
        Button("小宝") { selectedBaby = "小宝" }
        Button("新增宝宝") { selectedBaby = "新增宝宝" }
      } label: {
        metadataRow(
          icon: "face.smiling",
          title: "选择宝宝",
          value: selectedBaby
        )
      }
    }
    .padding(.horizontal, ShiguangTheme.Spacing.page)
    .background(ShiguangTheme.Warm.canvasRaised)
  }

  private var toolDock: some View {
    HStack {
      Menu {
        Button("生成笔记") { requestAI(.generate) }
          .accessibilityIdentifier("textEditor.ai.generate")
        Button("整理笔记") { requestAI(.organize) }
          .accessibilityIdentifier("textEditor.ai.organize")
        Button("润色笔记") { requestAI(.polish) }
          .accessibilityIdentifier("textEditor.ai.polish")
      } label: {
        VStack(spacing: 4) {
          if isAILoading {
            ProgressView()
          } else {
            Image(systemName: "wand.and.stars")
              .font(.system(size: 17, weight: .medium))
          }
          Text("AI 辅助")
            .font(.system(size: 10))
        }
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .frame(maxWidth: .infinity, minHeight: ShiguangTheme.Size.minimumTap)
      }
      .disabled(isAILoading)
      .accessibilityIdentifier("textEditor.ai")

      PhotosPicker(
        selection: $selectedPhotos,
        maxSelectionCount: 9,
        matching: .any(of: [.images, .videos])
      ) {
        VStack(spacing: 4) {
          Image(systemName: "photo")
            .font(.system(size: 17, weight: .medium))
          Text("图片")
            .font(.system(size: 10))
        }
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .frame(maxWidth: .infinity, minHeight: ShiguangTheme.Size.minimumTap)
      }

      toolButton(systemImage: "camera", label: "相机") {
        composerNotice = "相机入口已准备，选择照片/视频后可继续编辑。"
      }
      toolButton(
        systemImage: speechTranscriber.isListening ? "stop.fill" : "waveform",
        label: speechTranscriber.isListening ? "停止听写" : "语音转文字"
      ) {
        toggleSpeechTranscription()
      }
      .accessibilityIdentifier("textEditor.voiceToText")
      toolButton(systemImage: "location", label: "位置") {
        composerNotice = "位置功能需要你授权定位后接入。"
      }
    }
    .padding(.horizontal, ShiguangTheme.Spacing.sm)
    .padding(.top, ShiguangTheme.Spacing.xs)
    .padding(.bottom, ShiguangTheme.Spacing.sm)
    .background(ShiguangTheme.Warm.paper)
    .overlay(alignment: .top) {
      if speechTranscriber.isListening || speechTranscriber.message != nil {
        HStack(spacing: ShiguangTheme.Spacing.xxs) {
          Image(systemName: speechTranscriber.isListening ? "waveform" : "checkmark")
          Text(
            speechTranscriber.message
              ?? (speechTranscriber.isListening ? "正在听写…" : "语音已转成文字")
          )
        }
        .font(ShiguangTheme.Typography.caption)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .padding(.horizontal, ShiguangTheme.Spacing.sm)
        .padding(.vertical, ShiguangTheme.Spacing.xs)
        .background(ShiguangTheme.Warm.canvasRaised)
        .clipShape(Capsule())
        .offset(y: -30)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("voiceToText.status")
      } else if let composerNotice {
        Text(composerNotice)
          .font(ShiguangTheme.Typography.caption)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
          .padding(.horizontal, ShiguangTheme.Spacing.sm)
          .padding(.vertical, ShiguangTheme.Spacing.xs)
          .background(ShiguangTheme.Warm.canvasRaised)
          .clipShape(Capsule())
          .offset(y: -30)
      }
    }
  }

  private func requestAI(_ operation: NoteAIOperation) {
    composerNotice = nil
    pendingAIOperation = operation
    if hasAIPrivacyConsent {
      runAI(operation)
    } else {
      isAIConsentPresented = true
    }
  }

  private func runAI(_ operation: NoteAIOperation) {
    pendingAIOperation = nil
    aiTask?.cancel()
    isAILoading = true
    let currentTitle = title
    let currentText = text
    let currentTags = GrowthRecordTag.userVisible(tags)
    aiTask = Task {
      do {
        let request = try NoteAIRequest.validated(
          operation: operation,
          context: NoteAIContext(
            title: currentTitle,
            body: currentText,
            tags: currentTags
          )
        )
        let suggestion = try await aiClient.complete(request)
        guard !Task.isCancelled else { return }
        await MainActor.run {
          withAnimation(ShiguangTheme.Motion.standard) {
            aiSuggestion = suggestion
          }
          isAILoading = false
        }
      } catch is CancellationError {
        await MainActor.run { isAILoading = false }
      } catch let error as NoteAIError {
        await MainActor.run {
          composerNotice = aiMessage(for: error)
          isAILoading = false
        }
      } catch {
        await MainActor.run {
          composerNotice = "AI 暂时没有响应，草稿仍完整保留。"
          isAILoading = false
        }
      }
    }
  }

  private func applyAISuggestion() {
    guard let aiSuggestion else { return }
    title = aiSuggestion.title
    text = aiSuggestion.body
    withAnimation(ShiguangTheme.Motion.quick) {
      self.aiSuggestion = nil
    }
  }

  private func aiMessage(for error: NoteAIError) -> String {
    switch error {
    case .unavailable: "AI 服务尚未配置，请先设置安全代理。"
    case .unauthorized: "AI 登录已失效，请重新连接。"
    case .rateLimited: "今天的 AI 使用次数已达上限，请稍后再试。"
    case .inputTooLong: "当前笔记太长，请缩短后再试。"
    case .emptyInput: "先写下一点内容，再让 AI 帮你处理。"
    default: "AI 暂时没有响应，草稿仍完整保留。"
    }
  }

  private func metadataRow(
    icon: String,
    title: String,
    value: String
  ) -> some View {
    HStack(spacing: ShiguangTheme.Spacing.sm) {
      Image(systemName: icon)
        .frame(width: 22)
      Text(title)
      Spacer()
      Text(value)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      Image(systemName: "chevron.right")
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
    }
    .font(ShiguangTheme.Typography.callout)
    .foregroundStyle(ShiguangTheme.Warm.ink)
    .frame(minHeight: 48)
    .contentShape(Rectangle())
  }

  private func editorActionButton(
    systemImage: String,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Image(systemName: systemImage)
        .frame(
          width: ShiguangTheme.Size.minimumTap,
          height: ShiguangTheme.Size.minimumTap
        )
    }
    .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
  }

  private func toolButton(
    systemImage: String,
    label: String,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      toolLabel(systemImage: systemImage, text: label)
    }
  }

  private func toolLabel(systemImage: String, text: String) -> some View {
    VStack(spacing: 4) {
      Image(systemName: systemImage)
        .font(.system(size: 17, weight: .medium))
      Text(text)
        .font(.system(size: 10))
        .lineLimit(1)
        .minimumScaleFactor(0.72)
    }
    .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
    .frame(maxWidth: .infinity, minHeight: ShiguangTheme.Size.minimumTap)
  }

  private var canPublish: Bool {
    !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      || !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      || !selectedPhotos.isEmpty
  }

  private func toggleSpeechTranscription() {
    composerNotice = nil
    if !speechTranscriber.isListening {
      speechDraft = SpeechTranscriptDraft(existingText: text)
      isEditorFocused = false
    }
    speechTranscriber.toggle()
  }

  private func publish() {
    isLoadingMedia = true
    composerNotice = nil
    Task {
      let storedMedia: [StoredRecordMedia]
      do {
        storedMedia = try await loadSelectedMedia()
      } catch {
        composerNotice = "有媒体未能读取，请重新选择后再发布。"
        isLoadingMedia = false
        return
      }

      let didSubmit = await viewModel.submitJournal(
        title: title,
        text: text,
        mediaURLs: storedMedia.map(\.url),
        source: "我",
        visibility: visibility,
        childName: selectedBaby,
        tags: tags
      )
      isLoadingMedia = false
      if didSubmit {
        dismiss()
      } else {
        mediaStorage.remove(urls: storedMedia.map(\.url))
      }
    }
  }

  private func loadSelectedMedia() async throws -> [StoredRecordMedia] {
    var storedMedia: [StoredRecordMedia] = []
    do {
      for item in selectedPhotos {
        guard let data = try await item.loadTransferable(type: Data.self) else {
          throw CocoaError(.fileReadUnknown)
        }
        let type = preferredContentType(for: item)
        let url = try mediaStorage.store(
          data: data,
          fileExtension: type.preferredFilenameExtension ?? "asset"
        )
        storedMedia.append(
          StoredRecordMedia(url: url, kind: type.conforms(to: .movie) ? .video : .image)
        )
      }
      return storedMedia
    } catch {
      mediaStorage.remove(urls: storedMedia.map(\.url))
      throw error
    }
  }

  private func preferredContentType(for item: PhotosPickerItem) -> UTType {
    item.supportedContentTypes.first(where: { $0.conforms(to: .movie) })
      ?? item.supportedContentTypes.first(where: { $0.conforms(to: .image) })
      ?? .data
  }
}
