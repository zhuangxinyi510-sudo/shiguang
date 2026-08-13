import AVFAudio
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct RecordDestinationView: View {
  @ObservedObject var viewModel: TimelineViewModel
  @Environment(\.dismiss) private var dismiss
  let type: ShiguangRecordType

  var body: some View {
    Group {
      switch type {
      case .audio:
        AudioRecordView(viewModel: viewModel)
      case .media:
        MediaRecordView(viewModel: viewModel)
      case .importFromPlatform:
        ImportRecordView(viewModel: viewModel)
      case .journal:
        EmptyView()
      }
    }
    .presentationDragIndicator(.visible)
  }
}

private struct AudioRecordView: View {
  @ObservedObject var viewModel: TimelineViewModel
  @Environment(\.dismiss) private var dismiss
  @State private var recorder: AVAudioRecorder?
  @State private var isRecording = false
  @State private var elapsed: TimeInterval = 0
  @State private var message: String?
  @State private var timerTask: Task<Void, Never>?
  @State private var isPreparingRecording = false
  @State private var isSavingRecording = false
  @State private var pendingStoredURL: URL?
  @State private var saveTask: Task<Void, Never>?
  private let mediaStorage = RecordMediaStorage()

  var body: some View {
    ZStack {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()
      VStack(spacing: ShiguangTheme.Spacing.lg) {
        destinationHeader(
          title: "写录音",
          dismiss: dismiss,
          isDisabled: isPreparingRecording || isSavingRecording
        )
        Spacer()
        Text(format(elapsed))
          .font(.system(size: 46, weight: .semibold, design: .rounded))
          .monospacedDigit()
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .accessibilityIdentifier("audioRecorder.duration")
        Text(isRecording ? "正在记录，最长 10 分钟" : "点击开始记录这一刻")
          .font(ShiguangTheme.Typography.callout)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        Button {
          if isRecording { stopRecording() } else { startRecording() }
        } label: {
          Image(systemName: isRecording ? "stop.fill" : "mic.fill")
            .font(.system(size: 28, weight: .semibold))
            .foregroundStyle(ShiguangTheme.Brand.onChromatic)
            .frame(width: 78, height: 78)
            .background(isRecording ? ShiguangTheme.Brand.destructive : ShiguangTheme.Brand.audio)
            .clipShape(Circle())
        }
        .accessibilityLabel(isRecording ? "停止录音" : "开始录音")
        .accessibilityIdentifier("audioRecorder.toggle")
        .disabled(isPreparingRecording || isSavingRecording)
        if let message {
          Text(message)
            .font(ShiguangTheme.Typography.caption)
            .foregroundStyle(ShiguangTheme.Warm.accentPressed)
        }
        Spacer()
      }
      .padding(.horizontal, ShiguangTheme.Spacing.page)
    }
    .onDisappear { cleanUpAbandonedRecording() }
    .interactiveDismissDisabled(isPreparingRecording || isSavingRecording)
  }

  private func startRecording() {
    guard !isPreparingRecording, !isRecording else { return }
    isPreparingRecording = true
    AVAudioApplication.requestRecordPermission { granted in
      Task { @MainActor in
        defer { isPreparingRecording = false }
        guard granted else {
          message = "没有麦克风权限，请在系统设置中允许访问。"
          return
        }
        do {
          let session = AVAudioSession.sharedInstance()
          try session.setCategory(.record, mode: .default)
          try session.setActive(true)
          let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("m4a")
          let recorder = try AVAudioRecorder(
            url: url,
            settings: [
              AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
              AVSampleRateKey: 44_100,
              AVNumberOfChannelsKey: 1,
              AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
            ]
          )
          guard recorder.record() else {
            mediaStorage.remove(urls: [url])
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            message = "录音启动失败，请重试。"
            return
          }
          self.recorder = recorder
          self.isRecording = true
          self.elapsed = 0
          timerTask = Task { @MainActor in
            while !Task.isCancelled && isRecording {
              try? await Task.sleep(for: .seconds(1))
              elapsed = min(recorder.currentTime, 600)
              if elapsed >= 600 { stopRecording(); break }
            }
          }
        } catch {
          try? AVAudioSession.sharedInstance().setActive(
            false,
            options: .notifyOthersOnDeactivation
          )
          message = "录音启动失败，请重试。"
        }
      }
    }
  }

  private func stopRecording() {
    guard let recorder else { return }
    recorder.stop()
    isRecording = false
    timerTask?.cancel()
    let duration = recorder.currentTime
    self.recorder = nil
    defer {
      try? AVAudioSession.sharedInstance().setActive(
        false,
        options: .notifyOthersOnDeactivation
      )
    }
    guard let storedURL = try? mediaStorage.copy(
      url: recorder.url,
      removeSourceAfterSuccess: true
    ) else {
      mediaStorage.remove(urls: [recorder.url])
      message = "录音文件保存失败，请重试。"
      return
    }
    let record = GrowthRecord(
      id: UUID(),
      text: "",
      createdAt: Date(),
      kind: .audio,
      metadata: GrowthRecordMetadata(
        title: "新录音",
        mediaURL: storedURL,
        duration: duration,
        source: "我"
      )
    )
    pendingStoredURL = storedURL
    isSavingRecording = true
    saveTask = Task {
      let didAdd = await viewModel.add(record)
      if didAdd {
        pendingStoredURL = nil
        isSavingRecording = false
        if !Task.isCancelled {
          dismiss()
        }
      } else {
        mediaStorage.remove(urls: [storedURL])
        pendingStoredURL = nil
        isSavingRecording = false
      }
      saveTask = nil
    }
  }

  private func cleanUpAbandonedRecording() {
    timerTask?.cancel()
    saveTask?.cancel()
    if let recorder {
      recorder.stop()
      mediaStorage.remove(urls: [recorder.url])
      self.recorder = nil
      isRecording = false
    } else if saveTask == nil, let pendingStoredURL {
      mediaStorage.remove(urls: [pendingStoredURL])
      self.pendingStoredURL = nil
      isSavingRecording = false
    }
    try? AVAudioSession.sharedInstance().setActive(
      false,
      options: .notifyOthersOnDeactivation
    )
  }

  private func format(_ value: TimeInterval) -> String {
    String(format: "%02d:%02d", Int(value) / 60, Int(value) % 60)
  }
}

private struct MediaRecordView: View {
  @ObservedObject var viewModel: TimelineViewModel
  @Environment(\.dismiss) private var dismiss
  @State private var selectedItems: [PhotosPickerItem] = []
  @State private var message: String?
  @State private var isSaving = false
  private let mediaStorage = RecordMediaStorage()

  var body: some View {
    let selectedCount = selectedItems.count
    ZStack {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()
      VStack(spacing: ShiguangTheme.Spacing.lg) {
        destinationHeader(
          title: "传照片/视频",
          dismiss: dismiss,
          isDisabled: isSaving
        )
        Spacer()
        PhotosPicker(
          selection: $selectedItems,
          maxSelectionCount: 9,
          matching: .any(of: [.images, .videos])
        ) {
          VStack(spacing: ShiguangTheme.Spacing.sm) {
            Image(systemName: "photo.on.rectangle.angled")
              .font(.system(size: 42))
            Text(selectedCount == 0 ? "选择照片或视频" : "已选择 \(selectedCount) 项")
          }
          .foregroundStyle(ShiguangTheme.Brand.media)
          .frame(maxWidth: .infinity, minHeight: 160)
          .background(ShiguangTheme.Warm.paper)
          .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.card))
        }
        .accessibilityIdentifier("mediaPicker.select")
        Button("保存到时间轴") { save() }
          .font(ShiguangTheme.Typography.bodyEmphasized)
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .frame(maxWidth: .infinity, minHeight: 54)
          .background(ShiguangTheme.Warm.accent)
          .clipShape(Capsule())
          .disabled(selectedItems.isEmpty || isSaving)
          .opacity(selectedItems.isEmpty ? 0.55 : 1)
          .accessibilityIdentifier("mediaPicker.save")
        if let message { Text(message).font(ShiguangTheme.Typography.caption) }
        Spacer()
      }
      .padding(.horizontal, ShiguangTheme.Spacing.page)
    }
    .interactiveDismissDisabled(isSaving)
  }

  private func save() {
    isSaving = true
    message = nil
    Task {
      let storedMedia: [StoredRecordMedia]
      do {
        storedMedia = try await loadMedia()
      } catch {
        message = "有媒体未能读取，请重新选择。"
        isSaving = false
        return
      }
      if await viewModel.addMedia(items: storedMedia, source: "我") {
        dismiss()
      } else {
        mediaStorage.remove(urls: storedMedia.map(\.url))
        message = "保存失败，请重试。"
      }
      isSaving = false
    }
  }

  private func loadMedia() async throws -> [StoredRecordMedia] {
    var storedMedia: [StoredRecordMedia] = []
    do {
      for item in selectedItems {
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

private struct ImportRecordView: View {
  @ObservedObject var viewModel: TimelineViewModel
  @Environment(\.dismiss) private var dismiss
  @State private var isImporterPresented = false
  @State private var selectedURLs: [URL] = []
  @State private var message: String?
  @State private var isImporting = false
  private let mediaStorage = RecordMediaStorage()

  var body: some View {
    ZStack {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()
      VStack(spacing: ShiguangTheme.Spacing.lg) {
        destinationHeader(
          title: "其他平台导入",
          dismiss: dismiss,
          isDisabled: isImporting
        )
        Spacer()
        Image(systemName: "arrow.down.document")
          .font(.system(size: 42))
          .foregroundStyle(ShiguangTheme.Brand.platformImport)
        Text(selectedURLs.isEmpty ? "选择其他平台导出的文件" : "已选择 \(selectedURLs.count) 个文件")
          .font(ShiguangTheme.Typography.body)
        Button("选择文件") { isImporterPresented = true }
          .font(ShiguangTheme.Typography.bodyEmphasized)
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .frame(maxWidth: .infinity, minHeight: 54)
          .background(ShiguangTheme.Warm.accent)
          .clipShape(Capsule())
          .accessibilityIdentifier("importPicker.select")
        Button("导入到时间轴") { importFiles() }
          .disabled(selectedURLs.isEmpty || isImporting)
          .opacity(selectedURLs.isEmpty || isImporting ? 0.55 : 1)
          .accessibilityIdentifier("importPicker.confirm")
        if let message { Text(message).font(ShiguangTheme.Typography.caption) }
        Spacer()
      }
      .padding(.horizontal, ShiguangTheme.Spacing.page)
    }
    .fileImporter(
      isPresented: $isImporterPresented,
      allowedContentTypes: [.data, .image, .movie],
      allowsMultipleSelection: true
    ) { result in
      switch result {
      case .success(let urls): selectedURLs = urls
      case .failure: message = "文件读取失败，请重新选择。"
      }
    }
    .interactiveDismissDisabled(isImporting)
  }

  private func importFiles() {
    guard !isImporting else { return }
    isImporting = true
    message = nil
    var storedURLs: [URL] = []
    do {
      for url in selectedURLs {
        storedURLs.append(try mediaStorage.copy(url: url))
      }
    } catch {
      mediaStorage.remove(urls: storedURLs)
      message = "文件读取失败，请重新选择。"
      isImporting = false
      return
    }
    let record = GrowthRecord(
      id: UUID(),
      text: "导入的成长记录",
      createdAt: Date(),
      kind: .imported,
      metadata: GrowthRecordMetadata(
        mediaURLs: storedURLs,
        source: "其他平台"
      )
    )
    Task {
      if await viewModel.add(record) {
        dismiss()
      } else {
        mediaStorage.remove(urls: storedURLs)
        message = "导入失败，请重试。"
      }
      isImporting = false
    }
  }
}

private func destinationHeader(
  title: String,
  dismiss: DismissAction,
  isDisabled: Bool = false
) -> some View {
  HStack {
    Button("取消", action: dismiss.callAsFunction)
      .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      .disabled(isDisabled)
    Spacer()
    Text(title).font(ShiguangTheme.Typography.navigationTitle)
    Spacer()
    Color.clear.frame(width: 44)
  }
  .frame(height: ShiguangTheme.Size.topBar)
}
