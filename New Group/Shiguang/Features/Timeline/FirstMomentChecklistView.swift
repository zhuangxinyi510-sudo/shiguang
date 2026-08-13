import SwiftUI

// Hallmark · components: empty-record prompt + first-moment checklist
// genre: playful · theme: Shiguang Warm · states: ready · expanded · completed
// Hallmark · pre-emit critique: P5 H5 E4 S5 R5 V4
struct TimelineEmptyRecordPrompt: View {
  let onRecord: () -> Void
  let onBrowseFirstMoments: () -> Void

  var body: some View {
    VStack(spacing: ShiguangTheme.Spacing.md) {
      Image(systemName: "sparkles")
        .font(.system(size: 30, weight: .medium))
        .foregroundStyle(ShiguangTheme.Warm.accentPressed)
        .frame(width: 56, height: 56)
        .background(ShiguangTheme.Warm.accentSoft)
        .clipShape(Circle())

      VStack(spacing: ShiguangTheme.Spacing.xs) {
        Text("快来记录宝宝的成长吧")
          .font(ShiguangTheme.Typography.sectionTitle)
          .foregroundStyle(ShiguangTheme.Warm.ink)

        Text("从今天的一句话开始，慢慢点亮属于你们的时光。")
          .font(ShiguangTheme.Typography.callout)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
          .multilineTextAlignment(.center)
      }

      Button("记录这一刻", action: onRecord)
        .font(ShiguangTheme.Typography.bodyEmphasized)
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .frame(maxWidth: .infinity, minHeight: ShiguangTheme.Size.minimumTap)
        .background(ShiguangTheme.Warm.accent)
        .clipShape(Capsule())
        .buttonStyle(ShiguangPressButtonStyle())
        .accessibilityIdentifier("timeline.empty.record")

      Button("看看可以记录的第一次", action: onBrowseFirstMoments)
        .font(ShiguangTheme.Typography.callout)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .frame(minHeight: ShiguangTheme.Size.minimumTap)
        .accessibilityIdentifier("timeline.empty.firstMoments")
    }
    .padding(ShiguangTheme.Spacing.lg)
    .frame(maxWidth: 336)
    .background(.ultraThinMaterial)
    .background(ShiguangTheme.Warm.paper.opacity(0.88))
    .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.card, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: ShiguangTheme.Radius.card, style: .continuous)
        .stroke(ShiguangTheme.Warm.accentSoft, lineWidth: 1)
    }
    .shadow(color: ShiguangTheme.Warm.shadow, radius: 16, y: 7)
  }
}

struct FirstMomentChecklistView: View {
  let records: [GrowthRecord]
  let onStart: (FirstMomentTask) -> Void
  let onOpen: (GrowthRecord) -> Void

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var expandedCategory: FirstMomentCategory? = .language

  var body: some View {
    VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.sm) {
      VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.xs) {
        Text("成长第一次清单")
          .font(ShiguangTheme.Typography.sectionTitle)
          .foregroundStyle(ShiguangTheme.Warm.ink)

        Text("每个宝宝都有自己的节奏，这里只是帮你想起值得珍藏的瞬间。")
          .font(ShiguangTheme.Typography.callout)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
          .fixedSize(horizontal: false, vertical: true)
      }
      .padding(.bottom, ShiguangTheme.Spacing.xxs)

      ForEach(FirstMomentCategory.allCases, id: \.self) { category in
        categorySection(category)
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("firstMoment.checklist")
  }

  private func categorySection(_ category: FirstMomentCategory) -> some View {
    VStack(spacing: ShiguangTheme.Spacing.xs) {
      Button {
        withAnimation(reduceMotion ? nil : ShiguangTheme.Motion.quick) {
          expandedCategory = expandedCategory == category ? nil : category
        }
      } label: {
        HStack(spacing: ShiguangTheme.Spacing.sm) {
          Image(systemName: category.systemImage)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(ShiguangTheme.Warm.accentPressed)
            .frame(width: 34, height: 34)
            .background(ShiguangTheme.Warm.accentSoft)
            .clipShape(Circle())

          Text(category.title)
            .font(ShiguangTheme.Typography.bodyEmphasized)
            .foregroundStyle(ShiguangTheme.Warm.ink)

          Spacer()

          Text("\(FirstMomentTask.tasks(in: category).count) 项")
            .font(ShiguangTheme.Typography.caption)
            .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)

          Image(systemName: expandedCategory == category ? "chevron.up" : "chevron.down")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        }
        .padding(.horizontal, ShiguangTheme.Spacing.sm)
        .frame(minHeight: 52)
        .background(ShiguangTheme.Warm.canvasRaised)
        .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.control))
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityIdentifier("firstMoment.category.\(category.rawValue)")

      if expandedCategory == category {
        VStack(spacing: ShiguangTheme.Spacing.xs) {
          ForEach(FirstMomentTask.tasks(in: category)) { task in
            taskRow(task)
          }
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
      }
    }
  }

  private func taskRow(_ task: FirstMomentTask) -> some View {
    let record = records.first(where: task.matches)
    let isCompleted = record != nil

    return Button {
      if let record {
        onOpen(record)
      } else {
        onStart(task)
      }
    } label: {
      HStack(spacing: ShiguangTheme.Spacing.sm) {
        Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
          .font(.system(size: 19, weight: .medium))
          .foregroundStyle(
            isCompleted ? ShiguangTheme.Warm.accentPressed : ShiguangTheme.Warm.tertiaryInk
          )

        Text(task.title)
          .font(ShiguangTheme.Typography.callout)
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .frame(maxWidth: .infinity, alignment: .leading)

        Image(systemName: isCompleted ? "chevron.right" : "plus")
          .font(.system(size: 11, weight: .semibold))
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      }
      .padding(.horizontal, ShiguangTheme.Spacing.md)
      .frame(minHeight: 50)
      .background(ShiguangTheme.Warm.paper)
      .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.audio))
      .contentShape(Rectangle())
    }
    .buttonStyle(ShiguangPressButtonStyle())
    .accessibilityLabel("\(task.title)，\(isCompleted ? "已记录" : "点击记录")")
    .accessibilityIdentifier("firstMoment.task.\(task.id)")
  }
}
