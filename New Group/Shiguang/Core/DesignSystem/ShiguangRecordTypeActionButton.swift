import SwiftUI

enum ShiguangRecordType: String, CaseIterable, Identifiable {
  case journal
  case audio
  case media
  case importFromPlatform

  var id: String { rawValue }

  var title: String {
    switch self {
    case .journal: "写日记"
    case .audio: "写录音"
    case .media: "传照片/视频"
    case .importFromPlatform: "其他平台导入"
    }
  }

  /// These system glyphs are interaction fallbacks, not replacement brand assets.
  var fallbackSystemImage: String {
    switch self {
    case .journal: "note.text"
    case .audio: "mic"
    case .media: "photo"
    case .importFromPlatform: "arrow.right.to.line"
    }
  }

  var tint: Color {
    switch self {
    case .journal: ShiguangTheme.Brand.journal
    case .audio: ShiguangTheme.Brand.audio
    case .media: ShiguangTheme.Brand.media
    case .importFromPlatform: ShiguangTheme.Brand.platformImport
    }
  }
}

enum ShiguangActionStatus: Equatable {
  case ready
  case loading
  case success
  case failure
}

struct ShiguangRecordTypeActionButton: View {
  let type: ShiguangRecordType
  var status: ShiguangActionStatus = .ready
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      HStack(spacing: ShiguangTheme.Spacing.md) {
        Text(label)
          .font(ShiguangTheme.Typography.label)
          .foregroundStyle(labelColor)
          .lineLimit(1)

        icon
      }
      .frame(minHeight: ShiguangTheme.Size.minimumTap)
      .contentShape(Rectangle())
    }
    .buttonStyle(ShiguangPressButtonStyle())
    .disabled(status == .loading)
    .accessibilityLabel(label)
    .accessibilityValue(accessibilityValue)
    .accessibilityIdentifier("recordType.\(type.rawValue)")
  }

  @ViewBuilder
  private var icon: some View {
    ZStack {
      Circle()
        .fill(type.tint)

      switch status {
      case .ready:
        Image(systemName: type.fallbackSystemImage)
      case .loading:
        ProgressView()
          .tint(ShiguangTheme.Brand.onChromatic)
      case .success:
        Image(systemName: "checkmark")
      case .failure:
        Image(systemName: "exclamationmark")
      }
    }
    .font(.system(size: 21, weight: .medium))
    .foregroundStyle(ShiguangTheme.Brand.onChromatic)
    .frame(
      width: ShiguangTheme.Size.recordTypeIcon,
      height: ShiguangTheme.Size.recordTypeIcon
    )
    .shadow(color: type.tint.opacity(0.18), radius: 8, y: 4)
    .accessibilityHidden(true)
  }

  private var label: String {
    switch status {
    case .ready: type.title
    case .loading: "\(type.title)，处理中"
    case .success: "\(type.title)，已完成"
    case .failure: "\(type.title)，请重试"
    }
  }

  private var labelColor: Color {
    status == .failure ? ShiguangTheme.Brand.destructive : ShiguangTheme.Warm.ink
  }

  private var accessibilityValue: String {
    switch status {
    case .ready: "可用"
    case .loading: "处理中"
    case .success: "已完成"
    case .failure: "失败"
    }
  }
}
