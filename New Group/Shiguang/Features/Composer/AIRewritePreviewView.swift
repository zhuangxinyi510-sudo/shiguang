import SwiftUI

// Hallmark · component: AI rewrite preview · genre: playful · theme: Shiguang Warm
// states: default · loading · error · success · disabled
struct AIRewritePreviewView: View {
  let suggestion: NoteAISuggestion
  let onApply: () -> Void
  let onDiscard: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.sm) {
      HStack {
        Label("AI 建议", systemImage: "sparkles")
          .font(ShiguangTheme.Typography.bodyEmphasized)
          .foregroundStyle(ShiguangTheme.Warm.ink)
        Spacer()
        Button("放弃", action: onDiscard)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
          .accessibilityIdentifier("textEditor.aiSuggestion.discard")
      }

      if !suggestion.title.isEmpty {
        Text(suggestion.title)
          .font(ShiguangTheme.Typography.sectionTitle)
          .foregroundStyle(ShiguangTheme.Warm.ink)
      }
      Text(suggestion.body)
        .font(ShiguangTheme.Typography.callout)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .lineLimit(5)
        .accessibilityIdentifier("textEditor.aiSuggestion.body")

      Button("应用到日记", action: onApply)
        .font(ShiguangTheme.Typography.bodyEmphasized)
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .frame(maxWidth: .infinity, minHeight: ShiguangTheme.Size.minimumTap)
        .background(ShiguangTheme.Warm.accent)
        .clipShape(Capsule())
        .accessibilityIdentifier("textEditor.aiSuggestion.apply")
    }
    .padding(ShiguangTheme.Spacing.md)
    .background(.ultraThinMaterial)
    .background(ShiguangTheme.Warm.canvasRaised.opacity(0.92))
    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: 22, style: .continuous)
        .stroke(ShiguangTheme.Warm.accentSoft, lineWidth: 1)
    }
    .shadow(color: ShiguangTheme.Warm.shadow, radius: 18, y: 8)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("textEditor.aiSuggestion")
  }
}
