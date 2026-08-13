import SwiftUI

struct ShiguangPlanetEntryBar<AssistantVisual: View>: View {
  @ViewBuilder private let assistantVisual: () -> AssistantVisual
  let photoAction: () -> Void
  let assistantAction: () -> Void
  let planetAction: () -> Void
  let assistantAccessibilityLabel: String
  let assistantAccessibilityHint: String

  init(
    assistantAccessibilityLabel: String = "AI 对话",
    assistantAccessibilityHint: String = "点击后立即开始聆听",
    @ViewBuilder assistantVisual: @escaping () -> AssistantVisual,
    photoAction: @escaping () -> Void,
    assistantAction: @escaping () -> Void,
    planetAction: @escaping () -> Void
  ) {
    self.assistantVisual = assistantVisual
    self.photoAction = photoAction
    self.assistantAction = assistantAction
    self.planetAction = planetAction
    self.assistantAccessibilityLabel = assistantAccessibilityLabel
    self.assistantAccessibilityHint = assistantAccessibilityHint
  }

  var body: some View {
    HStack(spacing: ShiguangTheme.Spacing.sm) {
      Button(action: photoAction) {
        HStack(spacing: ShiguangTheme.Spacing.xs) {
          Image(systemName: "camera.fill")
            .font(.system(size: 15, weight: .semibold))
            .accessibilityHidden(true)
          Text("拍照")
            .font(ShiguangTheme.Typography.label)
            .lineLimit(1)
        }
        .frame(maxWidth: .infinity, minHeight: ShiguangTheme.Size.minimumTap)
        .contentShape(Rectangle())
      }
      .buttonStyle(ShiguangPressButtonStyle())
      .accessibilityLabel("拍照")
      .accessibilityHint("直接打开相机拍照")
      .accessibilityIdentifier("quickCapture.photo")

      Button(action: assistantAction) {
        assistantVisual()
          .frame(width: 58, height: 58)
          .accessibilityHidden(true)
      }
      .buttonStyle(ShiguangPressButtonStyle())
      .frame(minWidth: ShiguangTheme.Size.minimumTap, minHeight: ShiguangTheme.Size.minimumTap)
      .accessibilityLabel(assistantAccessibilityLabel)
      .accessibilityHint(assistantAccessibilityHint)
      .accessibilityIdentifier("quickCapture.aiAssistant")

      Button(action: planetAction) {
        HStack(spacing: ShiguangTheme.Spacing.xs) {
          Text("打开星球")
            .font(ShiguangTheme.Typography.bodyEmphasized)
            .lineLimit(1)
            .minimumScaleFactor(0.82)
          Image(systemName: "chevron.up.2")
            .font(.system(size: 12, weight: .semibold))
            .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: ShiguangTheme.Size.minimumTap)
        .contentShape(Rectangle())
      }
      .buttonStyle(ShiguangPressButtonStyle())
      .accessibilityLabel("打开星球")
      .accessibilityHint("进入成长星球")
      .accessibilityIdentifier("planet.open")
    }
    .foregroundStyle(ShiguangTheme.Warm.accentPressed)
    .padding(.horizontal, ShiguangTheme.Spacing.sm)
    .frame(height: ShiguangTheme.Size.planetEntry)
    .background(ShiguangTheme.Warm.canvasRaised.opacity(0.94))
    .clipShape(Capsule())
    .overlay {
      Capsule()
        .stroke(ShiguangTheme.Warm.accentSoft, lineWidth: 1)
    }
    .shadow(color: ShiguangTheme.Warm.shadow, radius: 12, y: 5)
  }
}
