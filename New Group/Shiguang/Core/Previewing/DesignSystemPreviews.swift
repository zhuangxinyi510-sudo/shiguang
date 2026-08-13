import SwiftUI

#Preview("Warm design system · iPhone 15 Pro") {
  ShiguangPreviewContainer {
    ZStack(alignment: .bottom) {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()

      VStack(spacing: 0) {
        ShiguangTopBar(
          title: "时光轴",
          showsTitleMenuIndicator: true
        ) {
          HStack(spacing: ShiguangTheme.Spacing.xs) {
            ShiguangRoundIconButton(
              systemImage: "line.3.horizontal",
              accessibilityLabel: "菜单",
              action: {}
            )
            ShiguangRoundIconButton(
              systemImage: "magnifyingglass",
              accessibilityLabel: "搜索",
              action: {}
            )
          }
        } trailing: {
          ShiguangRoundIconButton(
            systemImage: "ellipsis",
            accessibilityLabel: "更多",
            action: {}
          )
        }

        ScrollView {
          VStack(spacing: ShiguangTheme.Spacing.lg) {
            HStack(alignment: .center, spacing: ShiguangTheme.Spacing.xs) {
              ShiguangTimelineMarker(position: .first, isEmphasized: true)
                .frame(height: 54)
              Text(ShiguangPreviewFixtures.timelineAge)
                .font(ShiguangTheme.Typography.timelineTitle)
              Text("· \(ShiguangPreviewFixtures.timelineDate)")
                .font(ShiguangTheme.Typography.callout)
                .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
              Spacer()
            }

            VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.sm) {
              Text(ShiguangPreviewFixtures.journalExcerpt)
                .font(ShiguangTheme.Typography.body)
              ShiguangAudioStrip(
                style: .compact,
                progress: 0.36,
                elapsedText: "15秒",
                durationText: ShiguangPreviewFixtures.compactAudioDuration,
                isPlaying: false,
                onPlayPause: {}
              )
            }
            .padding(ShiguangTheme.Spacing.md)
            .background(ShiguangTheme.Warm.paper)
            .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.card))
            .shadow(color: ShiguangTheme.Warm.shadow, radius: 12, y: 4)

            VStack(alignment: .trailing, spacing: ShiguangTheme.Spacing.md) {
              ForEach(ShiguangRecordType.allCases) { type in
                ShiguangRecordTypeActionButton(type: type, action: {})
              }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
          }
          .padding(ShiguangTheme.Spacing.page)
          .padding(.bottom, 96)
        }
      }

      ShiguangPlanetEntryBar {
        ZStack {
          ShiguangPreviewPlanetPlaceholder()
          Image(systemName: "mic.fill")
            .foregroundStyle(ShiguangTheme.Warm.accent)
        }
      } photoAction: {} assistantAction: {} planetAction: {}
      .padding(.horizontal, ShiguangTheme.Spacing.xl)
      .padding(.bottom, ShiguangTheme.Spacing.sm)
    }
  }
}

#Preview("Audio player") {
  ShiguangPreviewContainer {
    ZStack {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()
      ShiguangAudioStrip(
        style: .player,
        progress: 0.08,
        elapsedText: ShiguangPreviewFixtures.playerElapsed,
        durationText: ShiguangPreviewFixtures.playerDuration,
        isPlaying: false,
        onPlayPause: {},
        onSeek: { _ in }
      )
      .padding(ShiguangTheme.Spacing.page)
    }
  }
}
