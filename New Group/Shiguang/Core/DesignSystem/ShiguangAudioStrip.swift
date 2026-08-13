import SwiftUI

enum ShiguangAudioStripStyle {
  case compact
  case player
}

struct ShiguangAudioStrip: View {
  let style: ShiguangAudioStripStyle
  let progress: Double
  let elapsedText: String
  let durationText: String
  let isPlaying: Bool
  let onPlayPause: () -> Void
  var onSeek: ((Double) -> Void)?

  var body: some View {
    Group {
      switch style {
      case .compact:
        compactStrip
      case .player:
        playerStrip
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("audioStrip")
  }

  private var compactStrip: some View {
    Button(action: onPlayPause) {
      HStack(spacing: ShiguangTheme.Spacing.sm) {
        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
          .font(.system(size: 13, weight: .semibold))
          .frame(width: 24, height: 24)
          .background(ShiguangTheme.Warm.paper)
          .clipShape(Circle())

        ShiguangWaveform(progress: normalizedProgress)

        Text(durationText)
          .font(ShiguangTheme.Typography.callout)
          .monospacedDigit()
      }
      .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      .padding(.horizontal, ShiguangTheme.Spacing.sm)
      .frame(maxWidth: .infinity, minHeight: ShiguangTheme.Size.audioCompact)
      .background(ShiguangTheme.Warm.controlFill)
      .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.audio))
    }
    .buttonStyle(ShiguangPressButtonStyle())
    .accessibilityLabel(isPlaying ? "暂停录音" : "播放录音")
    .accessibilityValue("\(elapsedText)，共\(durationText)")
  }

  private var playerStrip: some View {
    VStack(spacing: ShiguangTheme.Spacing.md) {
      HStack(spacing: ShiguangTheme.Spacing.sm) {
        Text(elapsedText)
        seekTrack
        Text(durationText)
      }
      .font(ShiguangTheme.Typography.callout)
      .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      .monospacedDigit()

      Button(action: onPlayPause) {
        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
          .font(.system(size: 22, weight: .semibold))
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
          .frame(
            width: ShiguangTheme.Size.minimumTap,
            height: ShiguangTheme.Size.minimumTap
          )
      }
      .buttonStyle(ShiguangPressButtonStyle())
      .accessibilityLabel(isPlaying ? "暂停录音" : "播放录音")
    }
    .padding(ShiguangTheme.Spacing.lg)
    .background(ShiguangTheme.Warm.paper)
    .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.card))
    .shadow(color: ShiguangTheme.Warm.shadow, radius: 14, y: 5)
  }

  private var seekTrack: some View {
    GeometryReader { proxy in
      ZStack(alignment: .leading) {
        Capsule()
          .fill(ShiguangTheme.Warm.rule)
          .frame(height: 2)

        Capsule()
          .fill(ShiguangTheme.Warm.ink)
          .frame(width: max(8, proxy.size.width * normalizedProgress), height: 2)

        Circle()
          .fill(ShiguangTheme.Warm.ink)
          .frame(width: 10, height: 10)
          .offset(x: max(0, (proxy.size.width - 10) * normalizedProgress))
      }
      .frame(maxHeight: .infinity)
      .contentShape(Rectangle())
      .gesture(
        DragGesture(minimumDistance: 0)
          .onChanged { value in
            onSeek?(min(max(value.location.x / max(proxy.size.width, 1), 0), 1))
          }
      )
    }
    .frame(height: ShiguangTheme.Size.minimumTap)
    .accessibilityElement()
    .accessibilityLabel("播放进度")
    .accessibilityValue("\(Int(normalizedProgress * 100))%")
    .accessibilityAdjustableAction { direction in
      let delta = direction == .increment ? 0.05 : -0.05
      onSeek?(min(max(normalizedProgress + delta, 0), 1))
    }
  }

  private var normalizedProgress: Double {
    min(max(progress, 0), 1)
  }
}

private struct ShiguangWaveform: View {
  let progress: Double
  private let bars: [CGFloat] = [8, 15, 24, 13, 20, 10, 17, 7]

  var body: some View {
    HStack(alignment: .center, spacing: 3) {
      ForEach(Array(bars.enumerated()), id: \.offset) { index, height in
        Capsule()
          .fill(
            Double(index) / Double(bars.count) <= progress
              ? ShiguangTheme.Warm.accent
              : ShiguangTheme.Warm.tertiaryInk
          )
          .frame(width: 2, height: height)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityHidden(true)
  }
}
