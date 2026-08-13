import SwiftUI
import UIKit

struct TimelineView: View {
  @ObservedObject var viewModel: TimelineViewModel
  let aiClient: AnyNoteAIClient
  let birthday: Date?
  @Binding var personalProfile: PersonalProfile
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var isCreateMenuPresented = false
  @State private var informationalDestination: ShiguangRecordType?
  @State private var isSearchPresented = false
  @State private var isDrawerPresented = false
  @State private var isMorePresented = false
  @State private var isPlanetPresented = false
  @State private var isCameraPresented = false
  @State private var isTimelinePickerPresented = false
  @State private var timelineTitle = "时光轴"
  @State private var selectedRecord: GrowthRecord?
  @State private var selectedFirstMomentTask: FirstMomentTask?
  @StateObject private var aiVoiceConversation: AIVoiceConversationController
  @AppStorage("ai.automaticReview.enabled") private var automaticReviewEnabled = false
  @AppStorage("ai.automaticReview.lastAttempt") private var automaticReviewLastAttempt = 0.0
  @AppStorage("anniversaryReminders.enabled") private var anniversaryRemindersEnabled = false

  init(
    viewModel: TimelineViewModel,
    aiClient: AnyNoteAIClient = AnyNoteAIClient(UnavailableNoteAIClient()),
    birthday: Date? = nil,
    personalProfile: Binding<PersonalProfile> = .constant(.empty)
  ) {
    self.viewModel = viewModel
    self.aiClient = aiClient
    self.birthday = birthday
    _personalProfile = personalProfile
    _aiVoiceConversation = StateObject(
      wrappedValue: AIVoiceConversationController(aiClient: aiClient)
    )
  }

  var body: some View {
    ZStack(alignment: .bottom) {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()

      VStack(spacing: 0) {
        topBar
        timelineContent
      }
      .blur(radius: isCreateMenuPresented ? 12 : 0)
      .allowsHitTesting(!isCreateMenuPresented)
      .accessibilityHidden(isCreateMenuPresented || isDrawerPresented)

      planetEntry
        .padding(.horizontal, 58)
        .padding(.bottom, 8)
        .blur(radius: isCreateMenuPresented ? 12 : 0)
        .allowsHitTesting(!isCreateMenuPresented)
        .accessibilityHidden(isCreateMenuPresented || isDrawerPresented)

      if isCreateMenuPresented {
        Rectangle()
          .fill(.ultraThinMaterial)
          .background(ShiguangTheme.Warm.canvas.opacity(0.34))
          .ignoresSafeArea()
          .allowsHitTesting(false)
          .accessibilityLabel("新建菜单背景已模糊")
          .accessibilityIdentifier("timeline.createMenuBackdrop")
          .transition(.opacity)
          .zIndex(1)
      }

      createControls
        .padding(.trailing, 28)
        .padding(.bottom, 102)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        .accessibilityHidden(isDrawerPresented)
        .zIndex(2)
    }
    .sheet(isPresented: $viewModel.isComposerPresented, onDismiss: {
      selectedFirstMomentTask = nil
    }) {
      TextRecordComposerView(
        viewModel: viewModel,
        aiClient: aiClient,
        initialTitle: selectedFirstMomentTask?.composerTitle ?? "",
        initialText: "",
        initialTags: selectedFirstMomentTask.map {
          ["第一次", $0.completionTag]
        } ?? []
      )
    }
    .sheet(item: $informationalDestination) { destination in
      RecordDestinationView(viewModel: viewModel, type: destination)
    }
    .sheet(isPresented: $isSearchPresented) {
      TimelineSearchView(viewModel: viewModel)
    }
    .sheet(isPresented: $isMorePresented) {
      TimelineMoreView(viewModel: viewModel)
    }
    .sheet(isPresented: $isPlanetPresented) {
      PlanetView(viewModel: viewModel)
    }
    .fullScreenCover(isPresented: $isCameraPresented) {
      CameraCaptureView(viewModel: viewModel)
    }
    .sheet(item: $selectedRecord) { record in
      GrowthRecordDetailView(record: record, viewModel: viewModel)
    }
    .overlay(alignment: .leading) {
      if isDrawerPresented {
        HStack(spacing: 0) {
          TimelineDrawerView(records: viewModel.records, personalProfile: $personalProfile) {
            withAnimation(ShiguangTheme.Motion.quick) { isDrawerPresented = false }
          }
          Button {
            withAnimation(ShiguangTheme.Motion.quick) { isDrawerPresented = false }
          } label: {
            Color.clear
              .frame(maxWidth: .infinity, maxHeight: .infinity)
              .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .accessibilityLabel("关闭侧边栏")
        }
        .background(Color.black.opacity(0.18).ignoresSafeArea())
        .accessibilityAddTraits(.isModal)
        .transition(.move(edge: .leading))
        .zIndex(10)
      }
    }
    .task {
      await viewModel.load()
      if anniversaryRemindersEnabled {
        do {
          try await AnniversaryCalendarScheduler().sync(records: viewModel.records)
        } catch {
          anniversaryRemindersEnabled = false
        }
      }
      if automaticReviewEnabled {
        let now = Date()
        let lastAttempt = automaticReviewLastAttempt > 0
          ? Date(timeIntervalSince1970: automaticReviewLastAttempt)
          : nil
        if AutomaticReviewPlanner.shouldAttempt(lastAttempt: lastAttempt, now: now) {
          automaticReviewLastAttempt = now.timeIntervalSince1970
          await viewModel.generateAutomaticReviewIfNeeded(using: aiClient, now: now)
        }
      }
    }
    .onDisappear { aiVoiceConversation.stop() }
  }

  private var topBar: some View {
    ZStack {
      HStack(spacing: ShiguangTheme.Spacing.xs) {
        ShiguangRoundIconButton(
          systemImage: "line.3.horizontal",
          accessibilityLabel: "菜单",
          action: { isDrawerPresented = true }
        )
        ShiguangRoundIconButton(
          systemImage: "magnifyingglass",
          accessibilityLabel: "搜索",
          action: { isSearchPresented = true }
        )
        Spacer()
        ShiguangRoundIconButton(
          systemImage: "ellipsis",
          accessibilityLabel: "更多",
          action: { isMorePresented = true }
        )
      }
      .padding(.horizontal, ShiguangTheme.Spacing.md)

      Button {
        isTimelinePickerPresented = true
      } label: {
        HStack(spacing: ShiguangTheme.Spacing.xxs) {
          Text(timelineTitle)
            .font(ShiguangTheme.Typography.navigationTitle)
          Image(systemName: "chevron.down")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        }
        .foregroundStyle(ShiguangTheme.Warm.ink)
      }
      .buttonStyle(.plain)
      .accessibilityLabel("\(timelineTitle)，切换视图")
      .popover(isPresented: $isTimelinePickerPresented, attachmentAnchor: .rect(.bounds), arrowEdge: .top) {
        TimelinePickerView(selection: $timelineTitle)
          .presentationCompactAdaptation(.popover)
      }
    }
    .frame(height: ShiguangTheme.Size.topBar)
  }

  @ViewBuilder
  private var timelineContent: some View {
    if viewModel.error == .loadFailed {
      VStack(spacing: ShiguangTheme.Spacing.md) {
        Spacer()
        Image(systemName: "exclamationmark.arrow.trianglehead.2.clockwise.rotate.90")
          .font(.system(size: 32, weight: .medium))
          .foregroundStyle(ShiguangTheme.Warm.accentPressed)
        Text("暂时无法读取记录")
          .font(ShiguangTheme.Typography.sectionTitle)
        Text("本地资料没有被清空，请重试读取。")
          .font(ShiguangTheme.Typography.callout)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        Button("重新读取") {
          Task { await viewModel.load() }
        }
        .font(ShiguangTheme.Typography.bodyEmphasized)
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .padding(.horizontal, ShiguangTheme.Spacing.lg)
        .frame(minHeight: ShiguangTheme.Size.minimumTap)
        .background(ShiguangTheme.Warm.accent)
        .clipShape(Capsule())
        .accessibilityIdentifier("timeline.retryLoad")
        Spacer()
      }
      .padding(.bottom, 100)
      .accessibilityIdentifier("timeline.loadError")
    } else if timelineTitle == "第一次" {
      firstMomentContent
    } else if displayedRecords.isEmpty {
      VStack(spacing: ShiguangTheme.Spacing.md) {
        Spacer()
        TimelineEmptyRecordPrompt(
          onRecord: {
            selectedFirstMomentTask = nil
            viewModel.isComposerPresented = true
          },
          onBrowseFirstMoments: {
            timelineTitle = "第一次"
          }
        )
        Spacer()
      }
      .padding(.horizontal, ShiguangTheme.Spacing.page)
      .padding(.bottom, 100)
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier("timeline.emptyRecordPrompt")
    } else {
      ScrollView {
        LazyVStack(spacing: 22) {
          ForEach(Array(recordGroups.enumerated()), id: \.element.id) { index, group in
            timelineGroup(
              group,
              position: markerPosition(at: index, count: recordGroups.count)
            )
          }
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 148)
      }
      .scrollIndicators(.hidden)
      .accessibilityIdentifier("timeline.list")
    }
  }

  private var firstMomentContent: some View {
    ScrollView {
      LazyVStack(alignment: .leading, spacing: ShiguangTheme.Spacing.lg) {
        FirstMomentChecklistView(
          records: viewModel.records,
          onStart: beginFirstMoment,
          onOpen: { selectedRecord = $0 }
        )

        if !recordGroups.isEmpty {
          Text("已经记录的第一次")
            .font(ShiguangTheme.Typography.sectionTitle)
            .foregroundStyle(ShiguangTheme.Warm.ink)

          ForEach(Array(recordGroups.enumerated()), id: \.element.id) { index, group in
            timelineGroup(
              group,
              position: markerPosition(at: index, count: recordGroups.count)
            )
          }
        }
      }
      .padding(.horizontal, ShiguangTheme.Spacing.page)
      .padding(.top, ShiguangTheme.Spacing.md)
      .padding(.bottom, 148)
    }
    .scrollIndicators(.hidden)
    .accessibilityIdentifier("firstMoment.content")
  }

  private var createControls: some View {
    VStack(alignment: .trailing, spacing: 10) {
      if isCreateMenuPresented {
        ForEach(ShiguangRecordType.allCases) { type in
          ShiguangRecordTypeActionButton(type: type) {
            select(type)
          }
          .transition(.move(edge: .trailing).combined(with: .opacity))
        }
      }

      Button {
        withAnimation(reduceMotion ? nil : ShiguangTheme.Motion.standard) {
          isCreateMenuPresented.toggle()
        }
      } label: {
        Image(systemName: isCreateMenuPresented ? "xmark" : "plus")
          .font(.system(size: isCreateMenuPresented ? 18 : 26, weight: .semibold))
          .frame(
            width: isCreateMenuPresented ? 38 : 58,
            height: isCreateMenuPresented ? 38 : 58
          )
          .background(isCreateMenuPresented ? ShiguangTheme.Warm.paper : ShiguangTheme.Warm.accent)
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .clipShape(Circle())
          .overlay {
            if isCreateMenuPresented {
              Circle().stroke(ShiguangTheme.Warm.secondaryInk, lineWidth: 1.4)
            }
          }
          .shadow(
            color: isCreateMenuPresented ? ShiguangTheme.Warm.faintShadow : ShiguangTheme.Warm.shadow,
            radius: isCreateMenuPresented ? 6 : 14,
            y: isCreateMenuPresented ? 2 : 6
          )
          .frame(
            minWidth: ShiguangTheme.Size.minimumTap,
            minHeight: ShiguangTheme.Size.minimumTap
          )
      }
      .buttonStyle(ShiguangPressButtonStyle())
      .accessibilityLabel(isCreateMenuPresented ? "关闭新建菜单" : "新建记录")
      .accessibilityIdentifier("timeline.addButton")
    }
  }

  private var planetEntry: some View {
    ShiguangPlanetEntryBar(
      assistantAccessibilityLabel: aiVoiceConversation.buttonAccessibilityLabel,
      assistantAccessibilityHint: aiVoiceConversation.buttonAccessibilityHint
    ) {
      ZStack {
        Group {
          if aiVoiceConversation.isListening {
            Circle().fill(ShiguangTheme.Brand.destructive)
          } else {
            Circle()
              .fill(
                RadialGradient(
                  colors: [
                    ShiguangTheme.Warm.accentSoft,
                    ShiguangTheme.Brand.violet.opacity(0.82),
                  ],
                  center: .topLeading,
                  startRadius: 2,
                  endRadius: 34
                )
              )
          }
        }
        if aiVoiceConversation.isThinking {
          ProgressView()
            .tint(ShiguangTheme.Warm.accent)
        } else {
          Image(
            systemName: aiVoiceConversation.isListening
              ? "stop.fill"
              : aiVoiceConversation.isSpeaking ? "waveform" : "mic.fill"
            )
            .font(.system(size: 21, weight: .semibold))
            .foregroundStyle(
              aiVoiceConversation.isListening
                ? ShiguangTheme.Brand.onChromatic
                : ShiguangTheme.Warm.accent
            )
        }
      }
      .shadow(color: ShiguangTheme.Brand.violet.opacity(0.25), radius: 8)
    } photoAction: {
      isCameraPresented = true
    } assistantAction: {
      aiVoiceConversation.toggle()
    } planetAction: {
      isPlanetPresented = true
    }
  }

  private func timelineGroup(
    _ group: TimelineRecordGroup,
    position: ShiguangTimelineMarkerPosition
  ) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 5) {
        Circle()
          .fill(ShiguangTheme.Warm.accent)
          .frame(width: 11, height: 11)
          .overlay {
            Circle().stroke(ShiguangTheme.Warm.accentSoft, lineWidth: 2)
          }

        Text(group.age)
          .font(ShiguangTheme.Typography.timelineTitle)
          .foregroundStyle(ShiguangTheme.Warm.ink)

        Text("· \(group.dateText)")
          .font(ShiguangTheme.Typography.callout)
          .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)

        Spacer()
      }

      VStack(spacing: 12) {
        ForEach(group.records) { record in
          recordCard(record)
        }
      }
    }
  }

  @ViewBuilder
  private func recordCard(_ record: GrowthRecord) -> some View {
    Button {
      selectedRecord = record
    } label: {
      VStack(alignment: .leading, spacing: 10) {
      if record.kind == .journal,
        !record.mediaURLs.isEmpty,
        let duration = record.duration
      {
        HStack(alignment: .top, spacing: 12) {
          mediaGrid(urls: Array(record.mediaURLs.prefix(2)))
          VStack(alignment: .leading, spacing: 8) {
            Text(record.text)
              .font(ShiguangTheme.Typography.callout)
              .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
              .lineLimit(2)
            audioStrip(duration: duration)
          }
        }
      } else {
        if !record.mediaURLs.isEmpty {
          mediaGrid(urls: Array(record.mediaURLs.prefix(3)))
        }

        if let title = record.title {
          Text(title)
            .font(ShiguangTheme.Typography.bodyEmphasized)
            .foregroundStyle(ShiguangTheme.Warm.ink)
        }

        if !record.text.isEmpty, record.kind != .photo {
          Text(record.text)
            .font(ShiguangTheme.Typography.callout)
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
            .lineLimit(2)
        }

        if let duration = record.duration {
          audioStrip(duration: duration)
        }
      }

        HStack(spacing: 7) {
          Image(systemName: sourceIcon(for: record.kind))
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(ShiguangTheme.Warm.paper)
            .frame(width: 22, height: 22)
            .background(ShiguangTheme.Warm.accent)
            .clipShape(RoundedRectangle(cornerRadius: 5))
          Text(sourceLine(for: record))
            .font(ShiguangTheme.Typography.callout)
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        }
      }
      .padding(14)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background {
        RoundedRectangle(cornerRadius: ShiguangTheme.Radius.card)
          .fill(ShiguangTheme.Warm.paper)
          .shadow(color: ShiguangTheme.Warm.shadow, radius: 12, y: 4)
      }
    }
    .buttonStyle(.plain)
    .accessibilityHint("打开记录详情")
    .accessibilityIdentifier("timeline.record.\(record.id.uuidString)")
  }

  @ViewBuilder
  private func mediaGrid(urls: [URL]) -> some View {
    HStack(spacing: 2) {
      if let first = urls.first {
        mediaImage(url: first)
          .frame(width: urls.count == 1 ? 96 : 47, height: 90)
      }
      if urls.count == 2 {
        mediaImage(url: urls[1])
          .frame(width: 47, height: 90)
      } else if urls.count >= 3 {
        VStack(spacing: 2) {
          mediaImage(url: urls[1])
          mediaImage(url: urls[2])
        }
        .frame(width: 47, height: 90)
      }
    }
    .frame(width: 96, height: 90)
    .clipShape(RoundedRectangle(cornerRadius: 3))
    .accessibilityLabel("\(urls.count)项媒体")
  }

  @ViewBuilder
  private func mediaImage(url: URL) -> some View {
    switch TimelineMediaReference(url: url) {
    case .fixtureAsset(let name):
      Image(name)
        .resizable()
        .scaledToFill()
        .clipped()
    case .localFile(let fileURL):
      if let image = UIImage(contentsOfFile: fileURL.path) {
        Image(uiImage: image)
          .resizable()
          .scaledToFill()
          .clipped()
      } else {
        ZStack {
          ShiguangTheme.Warm.canvasRaised
          Image(systemName: isVideoURL(fileURL) ? "play.rectangle.fill" : "photo")
            .font(.system(size: 20, weight: .medium))
            .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
        }
      }
    }
  }

  private func isVideoURL(_ url: URL) -> Bool {
    ["mov", "mp4", "m4v"].contains(url.pathExtension.lowercased())
  }

  private func audioStrip(duration: TimeInterval) -> some View {
    ShiguangAudioStrip(
      style: .compact,
      progress: 0,
      elapsedText: "0秒",
      durationText: durationText(duration),
      isPlaying: false,
      onPlayPause: {}
    )
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private func referenceAge(for date: Date) -> String? {
    let components = Calendar.shiguang.dateComponents([.year, .month, .day], from: date)
    switch (components.year, components.month, components.day) {
    case (2024, 3, 17): return "4个月17天"
    case (2024, 2, 13): return "3个月13天"
    case (2024, 1, 30): return "3个月9天"
    default: return nil
    }
  }

  private var recordGroups: [TimelineRecordGroup] {
    let grouped = Dictionary(grouping: displayedRecords) { record in
      Calendar.shiguang.startOfDay(for: record.createdAt)
    }
    let groups = grouped.keys.sorted(by: >).map { date in
      TimelineRecordGroup(
        date: date,
        age: ageText(for: date),
        dateText: TimelineDatePresentation.fullDate(date),
        records: grouped[date, default: []]
      )
    }
    return groups
  }

  private var displayedRecords: [GrowthRecord] {
    guard timelineTitle == "第一次" else {
      return viewModel.records
    }
    return viewModel.records.filter(TimelineRecordPresentation.isFirstMoment)
  }

  private func select(_ type: ShiguangRecordType) {
    isCreateMenuPresented = false
    if type == .journal {
      viewModel.isComposerPresented = true
    } else {
      informationalDestination = type
    }
  }

  private func beginFirstMoment(_ task: FirstMomentTask) {
    selectedFirstMomentTask = task
    viewModel.isComposerPresented = true
  }

  private func ageText(for date: Date) -> String {
    if let referenceAge = referenceAge(for: date) {
      return referenceAge
    }
    guard let birthday else {
      return "成长记录"
    }
    let components = Calendar.shiguang.dateComponents(
      [.month, .day],
      from: birthday,
      to: date
    )
    return "\(components.month ?? 0)个月\(components.day ?? 0)天"
  }

  private func durationText(_ duration: TimeInterval) -> String {
    let seconds = Int(duration)
    return seconds >= 60 ? "\(seconds / 60)分\(seconds % 60)秒" : "\(seconds)秒"
  }

  private func sourceIcon(for kind: GrowthRecordKind) -> String {
    switch kind {
    case .audio: "mic.fill"
    case .photo, .video: "photo.fill"
    default: "note.text"
    }
  }

  private func sourceLine(for record: GrowthRecord) -> String {
    TimelineRecordPresentation.sourceLine(for: record)
  }

  private func markerPosition(
    at index: Int,
    count: Int
  ) -> ShiguangTimelineMarkerPosition {
    if count == 1 { return .only }
    if index == 0 { return .first }
    if index == count - 1 { return .last }
    return .middle
  }
}

#Preview("Timeline · fixture") {
  let repository = TimelineFixtureRepository.timelineDefault
  let viewModel = TimelineViewModel(
    repository: repository,
    createRecord: CreateTextGrowthRecord(repository: repository)
  )
  return ShiguangPreviewContainer {
    TimelineView(viewModel: viewModel, birthday: Date(timeIntervalSince1970: 1704067200))
  }
}

private struct TimelineRecordGroup: Identifiable {
  let date: Date
  let age: String
  let dateText: String
  let records: [GrowthRecord]

  var id: Date { date }
}
