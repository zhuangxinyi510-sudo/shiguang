import SwiftUI
import UIKit

struct GrowthRecordDetailView: View {
  let record: GrowthRecord
  @ObservedObject var viewModel: TimelineViewModel
  @Environment(\.dismiss) private var dismiss
  @State private var presentedAlert: GrowthRecordDetailAlert?
  @State private var isDeleting = false

  var body: some View {
    ZStack {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()

      VStack(spacing: 0) {
        topBar
        Divider().overlay(ShiguangTheme.Warm.rule)

        ScrollView {
          VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.lg) {
            metadata
            media
            content
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(.horizontal, ShiguangTheme.Spacing.page)
          .padding(.vertical, ShiguangTheme.Spacing.lg)
        }
        .accessibilityIdentifier("recordDetail.view")
      }
    }
    .alert(item: $presentedAlert) { alert in
      switch alert {
      case .deleteConfirmation:
        Alert(
          title: Text("删除这条记录？"),
          message: Text("删除后无法恢复，未被其他记录使用的本地附件也会一并清理。"),
          primaryButton: .destructive(Text("删除"), action: deleteRecord),
          secondaryButton: .cancel(Text("取消"))
        )
      case .deleteFailed:
        Alert(
          title: Text("暂时无法删除"),
          message: Text("这条记录仍然保留在时间轴中，请稍后重试。"),
          dismissButton: .cancel(Text("知道了"), action: viewModel.clearError)
        )
      case .mediaCleanupFailed:
        Alert(
          title: Text("记录已删除，但附件清理未完成"),
          message: Text("记录已经删除，部分本地附件会在后续清理。"),
          dismissButton: .cancel(Text("知道了")) {
            viewModel.clearError()
            dismiss()
          }
        )
      }
    }
    .interactiveDismissDisabled(isDeleting)
  }

  private var topBar: some View {
    ZStack {
      HStack {
        Button {
          dismiss()
        } label: {
          Image(systemName: "chevron.left")
            .frame(width: ShiguangTheme.Size.minimumTap, height: ShiguangTheme.Size.minimumTap)
        }
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .accessibilityLabel("返回")

        Spacer()

        Button {
          presentedAlert = .deleteConfirmation
        } label: {
          Group {
            if isDeleting {
              ProgressView()
            } else {
              Image(systemName: "trash")
            }
          }
          .frame(width: ShiguangTheme.Size.minimumTap, height: ShiguangTheme.Size.minimumTap)
        }
        .foregroundStyle(ShiguangTheme.Brand.destructive)
        .disabled(isDeleting)
        .accessibilityLabel("删除记录")
        .accessibilityIdentifier("recordDetail.deleteButton")
      }

      Text(detailTitle)
        .font(ShiguangTheme.Typography.navigationTitle)
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .allowsHitTesting(false)
    }
    .padding(.horizontal, ShiguangTheme.Spacing.xs)
    .frame(height: ShiguangTheme.Size.topBar)
  }

  private var metadata: some View {
    HStack(spacing: ShiguangTheme.Spacing.xs) {
      Text(detailDate)
      Text("|")
        .foregroundStyle(ShiguangTheme.Warm.rule)
      Text(record.visibility ?? "仅家人可见")
    }
    .font(ShiguangTheme.Typography.caption)
    .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
    .frame(maxWidth: .infinity, alignment: .center)
  }

  @ViewBuilder
  private var media: some View {
    if let duration = record.duration {
      ShiguangAudioStrip(
        style: .player,
        progress: 0,
        elapsedText: "00:00",
        durationText: durationText(duration),
        isPlaying: false,
        onPlayPause: {}
      )
    }

    if !record.mediaURLs.isEmpty {
      LazyVGrid(
        columns: [GridItem(.flexible()), GridItem(.flexible())],
        spacing: ShiguangTheme.Spacing.xs
      ) {
        ForEach(record.mediaURLs, id: \.absoluteString) { url in
          detailMedia(url: url)
            .aspectRatio(1, contentMode: .fill)
            .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.small))
        }
      }
    }
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.sm) {
      if let title = record.title, !title.isEmpty {
        Text(title)
          .font(ShiguangTheme.Typography.sectionTitle)
          .foregroundStyle(ShiguangTheme.Warm.ink)
      }

      if !record.text.isEmpty {
        Text(record.text)
          .font(ShiguangTheme.Typography.body)
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .lineSpacing(5)
          .textSelection(.enabled)
      } else if record.title == nil {
        Text(TimelineRecordPresentation.primaryText(for: record))
          .font(ShiguangTheme.Typography.body)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      }

      HStack(spacing: ShiguangTheme.Spacing.xs) {
        Image(systemName: "person.crop.circle")
        Text(TimelineRecordPresentation.sourceLine(for: record))
      }
      .font(ShiguangTheme.Typography.callout)
      .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      .padding(.top, ShiguangTheme.Spacing.xs)
    }
  }

  @ViewBuilder
  private func detailMedia(url: URL) -> some View {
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
          Image(systemName: isVideo(fileURL) ? "play.rectangle.fill" : "photo")
            .font(.system(size: 28, weight: .medium))
            .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
        }
      }
    }
  }

  private var detailTitle: String {
    switch record.kind {
    case .audio: "录音"
    case .photo: "照片"
    case .video: "视频"
    case .imported: "导入记录"
    case .journal, .text: "日记"
    }
  }

  private var detailDate: String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "zh_CN")
    formatter.timeZone = Calendar.shiguang.timeZone
    formatter.dateFormat = "yyyy年M月d日 HH:mm"
    return formatter.string(from: record.createdAt)
  }

  private func durationText(_ duration: TimeInterval) -> String {
    String(format: "%02d:%02d", Int(duration) / 60, Int(duration) % 60)
  }

  private func isVideo(_ url: URL) -> Bool {
    ["mov", "mp4", "m4v"].contains(url.pathExtension.lowercased())
  }

  private func deleteRecord() {
    guard !isDeleting else { return }
    isDeleting = true
    Task {
      let didDelete = await viewModel.delete(id: record.id)
      isDeleting = false
      if didDelete {
        if viewModel.error == .mediaCleanupFailed {
          presentedAlert = .mediaCleanupFailed
        } else {
          dismiss()
        }
      } else if viewModel.error == .deleteFailed {
        presentedAlert = .deleteFailed
      }
    }
  }
}

private enum GrowthRecordDetailAlert: Int, Identifiable {
  case deleteConfirmation
  case deleteFailed
  case mediaCleanupFailed

  var id: Int { rawValue }
}
