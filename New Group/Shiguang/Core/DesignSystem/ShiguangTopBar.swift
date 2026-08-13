import SwiftUI

struct ShiguangTopBar<Leading: View, Trailing: View>: View {
  let title: String
  let showsTitleMenuIndicator: Bool
  @ViewBuilder private let leading: () -> Leading
  @ViewBuilder private let trailing: () -> Trailing

  init(
    title: String,
    showsTitleMenuIndicator: Bool = false,
    @ViewBuilder leading: @escaping () -> Leading,
    @ViewBuilder trailing: @escaping () -> Trailing
  ) {
    self.title = title
    self.showsTitleMenuIndicator = showsTitleMenuIndicator
    self.leading = leading
    self.trailing = trailing
  }

  var body: some View {
    ZStack {
      HStack(spacing: ShiguangTheme.Spacing.xs) {
        leading()
        Spacer(minLength: ShiguangTheme.Spacing.sm)
        trailing()
      }

      HStack(spacing: ShiguangTheme.Spacing.xxs) {
        Text(title)
          .font(ShiguangTheme.Typography.navigationTitle)
          .lineLimit(1)

        if showsTitleMenuIndicator {
          Image(systemName: "chevron.down")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
            .accessibilityHidden(true)
        }
      }
      .foregroundStyle(ShiguangTheme.Warm.ink)
      .padding(.horizontal, 104)
      .accessibilityElement(children: .combine)
    }
    .frame(height: ShiguangTheme.Size.topBar)
    .padding(.horizontal, ShiguangTheme.Spacing.md)
  }
}

extension ShiguangTopBar where Leading == EmptyView, Trailing == EmptyView {
  init(title: String, showsTitleMenuIndicator: Bool = false) {
    self.init(
      title: title,
      showsTitleMenuIndicator: showsTitleMenuIndicator,
      leading: { EmptyView() },
      trailing: { EmptyView() }
    )
  }
}

struct ShiguangRoundIconButton: View {
  let systemImage: String
  let accessibilityLabel: String
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Image(systemName: systemImage)
        .font(.system(size: 18, weight: .medium))
        .frame(
          width: ShiguangTheme.Size.topBarIcon,
          height: ShiguangTheme.Size.topBarIcon
        )
        .background(ShiguangTheme.Warm.paper.opacity(0.76))
        .foregroundStyle(ShiguangTheme.Warm.accentPressed)
        .clipShape(Circle())
    }
    .buttonStyle(ShiguangPressButtonStyle())
    .accessibilityLabel(accessibilityLabel)
  }
}

struct ShiguangPressButtonStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed ? 0.97 : 1)
      .opacity(configuration.isPressed ? 0.82 : 1)
      .animation(reduceMotion ? nil : ShiguangTheme.Motion.quick, value: configuration.isPressed)
  }
}
