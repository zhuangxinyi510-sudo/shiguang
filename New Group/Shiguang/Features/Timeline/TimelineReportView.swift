import SwiftUI
import UIKit

// Hallmark · pre-emit critique: P5 H5 E5 S5 R5 V4
// Designed as an app surface; tokens and interaction conventions come from ShiguangTheme.
struct TimelineStatsView: View {
  @Environment(\.dismiss) private var dismiss
  let records: [GrowthRecord]
  private let now: Date
  @State private var period: TimelineReportPeriod = .month

  private let calendar = Calendar.shiguang

  private var statistics: TimelineStatistics {
    TimelineStatistics(records: records, calendar: calendar)
  }

  init(records: [GrowthRecord], now: Date = Date()) {
    self.records = records
    self.now = now
  }

  private var displayYear: Int {
    calendar.component(.year, from: now)
  }

  var body: some View {
    ZStack {
      ShiguangTheme.Warm.reportChrome.ignoresSafeArea()

      VStack(spacing: 0) {
        reportHeader

        Group {
          switch period {
          case .month:
            monthlyReport
          case .year:
            annualReport
          }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ShiguangTheme.Warm.canvas)
        .clipShape(
          .rect(
            topLeadingRadius: 30,
            topTrailingRadius: 30
          )
        )
      }
    }
    .presentationBackground(ShiguangTheme.Warm.reportChrome)
    .presentationDragIndicator(.hidden)
  }

  private var reportHeader: some View {
    ZStack {
      HStack {
        Button(action: dismiss.callAsFunction) {
          Image(systemName: "chevron.down")
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
            .frame(width: ShiguangTheme.Size.minimumTap, height: ShiguangTheme.Size.minimumTap)
            .background(ShiguangTheme.Warm.paper)
            .clipShape(Circle())
            .shadow(color: ShiguangTheme.Warm.faintShadow, radius: 8, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("关闭记录报告")

        Spacer()
      }

      HStack(spacing: 0) {
        ForEach(TimelineReportPeriod.allCases) { item in
          Button {
            withAnimation(ShiguangTheme.Motion.quick) {
              period = item
            }
          } label: {
            Text(item.rawValue)
              .font(ShiguangTheme.Typography.bodyEmphasized)
              .foregroundStyle(ShiguangTheme.Warm.ink)
              .frame(maxWidth: .infinity, minHeight: 42)
              .background(period == item ? ShiguangTheme.Warm.heatLow : ShiguangTheme.Warm.paper)
              .clipShape(Capsule())
          }
          .buttonStyle(.plain)
          .accessibilityAddTraits(period == item ? .isSelected : [])
          .accessibilityIdentifier("timeline.stats.\(item.accessibilityID)")
        }
      }
      .padding(5)
      .frame(width: 208, height: 52)
      .background(ShiguangTheme.Warm.paper)
      .clipShape(Capsule())
      .shadow(color: ShiguangTheme.Warm.shadow, radius: 12, y: 4)
    }
    .padding(.horizontal, ShiguangTheme.Spacing.page)
    .frame(height: 78)
  }

  private var monthlyReport: some View {
    VStack(spacing: 0) {
      weekdayHeader
      Divider().overlay(ShiguangTheme.Warm.rule)

      ScrollView(showsIndicators: false) {
        LazyVStack(spacing: 38) {
          ForEach(monthsForMonthlyReport, id: \.self) { month in
            monthSection(month)
          }
        }
        .padding(.horizontal, ShiguangTheme.Spacing.page)
        .padding(.top, 12)
        .padding(.bottom, ShiguangTheme.Spacing.xxl)
      }
      .accessibilityIdentifier("timeline.stats.monthlyScroll")
    }
  }

  private var weekdayHeader: some View {
    HStack(spacing: 0) {
      ForEach(["日", "一", "二", "三", "四", "五", "六"], id: \.self) { weekday in
        Text(weekday)
          .font(ShiguangTheme.Typography.caption)
          .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
          .frame(maxWidth: .infinity)
      }
    }
    .padding(.horizontal, ShiguangTheme.Spacing.page)
    .frame(height: 42)
  }

  private func monthSection(_ monthDate: Date) -> some View {
    let year = calendar.component(.year, from: monthDate)
    let month = calendar.component(.month, from: monthDate)
    let count = statistics.recordCount(year: year, month: month)
    let dayCount = statistics.distinctRecordDayCount(year: year, month: month)

    return VStack(alignment: .leading, spacing: 20) {
      HStack(alignment: .center) {
        VStack(alignment: .leading, spacing: 5) {
          Text(verbatim: "\(year)-\(String(format: "%02d", month))")
            .font(ShiguangTheme.Typography.sectionTitle)
            .foregroundStyle(ShiguangTheme.Warm.ink)
            .accessibilityIdentifier(
              "timeline.stats.month.\(year)-\(String(format: "%02d", month))"
            )
          Text("\(count)条记录·\(dayCount)天记录")
            .font(ShiguangTheme.Typography.caption)
            .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
        }
        Spacer()
        Image(systemName: "arrow.clockwise")
          .font(.system(size: 19, weight: .medium))
          .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
          .accessibilityHidden(true)
      }

      LazyVGrid(
        columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: 7),
        spacing: 11
      ) {
        ForEach(
          Array(TimelineCalendarPresentation.days(in: monthDate, calendar: calendar).enumerated()),
          id: \.offset
        ) { _, day in
          if let day {
            dayCell(day, monthDate: monthDate)
          } else {
            Color.clear.frame(height: 40)
          }
        }
      }
    }
  }

  private func dayCell(_ day: Int, monthDate: Date) -> some View {
    let count = recordCount(on: day, in: monthDate)
    return Text("\(day)")
      .font(ShiguangTheme.Typography.callout)
      .foregroundStyle(ShiguangTheme.Warm.accentPressed)
      .frame(maxWidth: .infinity, minHeight: 40)
      .background(dayBackground(for: count))
      .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
      .accessibilityLabel("\(day)日—\(count)条记录")
  }

  private var annualReport: some View {
    ScrollView(showsIndicators: false) {
      VStack(alignment: .leading, spacing: 26) {
        yearHeading
        annualDistributionCard
        annualOverviewCard
        annualMomentsSection
      }
      .padding(.horizontal, ShiguangTheme.Spacing.page)
      .padding(.top, 28)
      .padding(.bottom, ShiguangTheme.Spacing.xxl)
    }
    .accessibilityIdentifier("timeline.stats.annualScroll")
  }

  private var yearHeading: some View {
    HStack(alignment: .center) {
      VStack(alignment: .leading, spacing: 7) {
        HStack(spacing: 7) {
          Text(verbatim: "\(displayYear)年")
            .font(ShiguangTheme.Typography.sectionTitle)
          Image(systemName: "chevron.down")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        }
        Text("\(statistics.recordCount(inYear: displayYear))条记录·\(statistics.distinctRecordDayCount(inYear: displayYear))天记录")
          .font(ShiguangTheme.Typography.caption)
          .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
      }
      Spacer()
      Image(systemName: "arrow.clockwise")
        .font(.system(size: 19, weight: .medium))
        .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
        .accessibilityHidden(true)
    }
  }

  private var annualDistributionCard: some View {
    VStack(alignment: .leading, spacing: 14) {
      sectionTitle("全年记录分布")

      AnnualDistributionChart(values: statistics.monthlyRecordCounts(inYear: displayYear))
        .frame(height: 154)

      HStack(spacing: 0) {
        ForEach(1...12, id: \.self) { month in
          Text("\(month)月")
            .font(.system(size: 10, weight: .regular))
            .foregroundStyle(ShiguangTheme.Warm.accentPressed)
            .frame(maxWidth: .infinity)
        }
      }

      VStack(alignment: .leading, spacing: 4) {
        Text("年度简介")
          .font(ShiguangTheme.Typography.label)
          .foregroundStyle(ShiguangTheme.Warm.ink)
        Text("这一年，我们记录下了许多平凡却重要的瞬间。\n那些关于成长、陪伴和第一次的小片段，慢慢组成了这一年……")
          .font(ShiguangTheme.Typography.callout)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
          .lineSpacing(3)
          .lineLimit(3)
      }
    }
    .padding(14)
    .background(ShiguangTheme.Warm.reportCard)
    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    .shadow(color: ShiguangTheme.Warm.faintShadow, radius: 10, y: 4)
  }

  private var annualOverviewCard: some View {
    VStack(alignment: .leading, spacing: 16) {
      sectionTitle("全年数据总览")

      LazyVGrid(
        columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3),
        alignment: .leading,
        spacing: 22
      ) {
        reportMetric(
          icon: "doc.text",
          tint: ShiguangTheme.Warm.heatMedium,
          value: statistics.recordCount(inYear: displayYear),
          label: "全部记录"
        )
        reportMetric(
          icon: "photo.on.rectangle.angled",
          tint: ShiguangTheme.Warm.heatMedium,
          value: statistics.distinctRecordDayCount(inYear: displayYear),
          label: "记录天数"
        )
        reportMetric(
          icon: "star.fill",
          tint: ShiguangTheme.Warm.chartFill,
          value: statistics.firstMomentCount(inYear: displayYear),
          label: "解锁第一次"
        )
        reportMetric(
          icon: "photo",
          tint: ShiguangTheme.Brand.media,
          value: statistics.mediaRecordCount(inYear: displayYear),
          label: "照片/视频"
        )
        reportMetric(
          icon: "mic.fill",
          tint: ShiguangTheme.Brand.audio,
          value: statistics.audioRecordCount(inYear: displayYear),
          label: "录音记录"
        )
      }
    }
    .padding(16)
    .background(ShiguangTheme.Warm.reportCard)
    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    .shadow(color: ShiguangTheme.Warm.faintShadow, radius: 10, y: 4)
  }

  private var annualMomentsSection: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text("年度重要时刻")
        .font(ShiguangTheme.Typography.sectionTitle)
        .foregroundStyle(ShiguangTheme.Warm.ink)

      ScrollView(.horizontal, showsIndicators: false) {
        LazyHStack(spacing: 10) {
          ForEach(annualMoments) { record in
            AnnualMomentCard(record: record)
          }
        }
      }
    }
  }

  private func sectionTitle(_ title: String) -> some View {
    HStack(spacing: 7) {
      Text(title)
        .font(ShiguangTheme.Typography.label)
        .foregroundStyle(ShiguangTheme.Warm.ink)
      Image(systemName: "info.circle")
        .font(.system(size: 11))
        .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
        .accessibilityHidden(true)
      Spacer()
    }
    .padding(.bottom, 8)
    .overlay(alignment: .bottom) {
      Rectangle()
        .fill(ShiguangTheme.Warm.accentSoft)
        .frame(height: 1)
    }
  }

  private func reportMetric(
    icon: String,
    tint: Color,
    value: Int,
    label: String
  ) -> some View {
    VStack(alignment: .leading, spacing: 5) {
      HStack(spacing: 6) {
        Image(systemName: icon)
          .font(.system(size: 18, weight: .medium))
          .foregroundStyle(tint)
        Text("\(value)")
          .font(.system(size: 23, weight: .regular))
          .foregroundStyle(ShiguangTheme.Warm.ink)
      }
      Text(label)
        .font(ShiguangTheme.Typography.caption)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .lineLimit(1)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private var monthsForMonthlyReport: [Date] {
    TimelineCalendarPresentation.months(
      containing: records.map(\.createdAt),
      through: now,
      calendar: calendar
    )
  }

  private var annualMoments: [GrowthRecord] {
    let yearRecords = records.filter {
      calendar.component(.year, from: $0.createdAt) == displayYear
    }
    let tagged = yearRecords.filter { $0.tags.contains("第一次") }
    return Array((tagged.isEmpty ? yearRecords : tagged).prefix(6))
  }

  private func recordCount(on day: Int, in monthDate: Date) -> Int {
    let year = calendar.component(.year, from: monthDate)
    let month = calendar.component(.month, from: monthDate)
    return records.lazy.filter { record in
      calendar.component(.year, from: record.createdAt) == year
        && calendar.component(.month, from: record.createdAt) == month
        && calendar.component(.day, from: record.createdAt) == day
    }.count
  }

  private func dayBackground(for count: Int) -> Color {
    switch count {
    case 0: ShiguangTheme.Warm.controlFill
    case 1: ShiguangTheme.Warm.heatLow
    case 2: ShiguangTheme.Warm.heatMedium
    default: ShiguangTheme.Warm.accentPressed
    }
  }
}

private enum TimelineReportPeriod: String, CaseIterable, Identifiable {
  case month = "月"
  case year = "年"

  var id: String { rawValue }
  var accessibilityID: String { self == .month ? "month" : "year" }
}

private struct AnnualDistributionChart: View {
  let values: [Int]

  var body: some View {
    GeometryReader { proxy in
      let points = chartPoints(in: proxy.size)

      ZStack {
        VStack(spacing: 0) {
          ForEach(0..<4, id: \.self) { index in
            Rectangle()
              .fill(ShiguangTheme.Warm.accentSoft)
              .frame(height: index == 3 ? 0 : 1)
            if index < 3 { Spacer() }
          }
        }

        areaPath(points: points, size: proxy.size)
          .fill(
            LinearGradient(
              colors: [
                ShiguangTheme.Warm.chartFill.opacity(0.38),
                ShiguangTheme.Warm.chartFill.opacity(0.04),
              ],
              startPoint: .top,
              endPoint: .bottom
            )
          )

        linePath(points: points)
          .stroke(
            ShiguangTheme.Warm.chartFill,
            style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
          )

        ForEach(Array(points.enumerated()), id: \.offset) { _, point in
          Circle()
            .fill(ShiguangTheme.Warm.accent)
            .frame(width: 5, height: 5)
            .position(point)
        }

        if let peak = peakAnnotation(in: points) {
          Rectangle()
            .fill(
              LinearGradient(
                colors: [
                  ShiguangTheme.Warm.accent.opacity(0.86),
                  ShiguangTheme.Warm.accent.opacity(0.04),
                ],
                startPoint: .top,
                endPoint: .bottom
              )
            )
            .frame(width: 10, height: max(18, proxy.size.height - peak.point.y - 8))
            .position(x: peak.point.x, y: peak.point.y + (proxy.size.height - peak.point.y) / 2)

          Text("\(peak.value)条")
            .font(ShiguangTheme.Typography.callout)
            .foregroundStyle(ShiguangTheme.Warm.accentPressed)
            .position(x: peak.point.x, y: max(9, peak.point.y - 15))
        }
      }
    }
  }

  private func chartPoints(in size: CGSize) -> [CGPoint] {
    let safeValues = values.isEmpty ? Array(repeating: 0, count: 12) : values
    let maximum = max(1, safeValues.max() ?? 1)
    let horizontalStep = size.width / CGFloat(max(1, safeValues.count - 1))
    let topInset: CGFloat = 18
    let bottomInset: CGFloat = 12
    let usableHeight = max(1, size.height - topInset - bottomInset)

    return safeValues.enumerated().map { index, value in
      let normalized = CGFloat(value) / CGFloat(maximum)
      return CGPoint(
        x: CGFloat(index) * horizontalStep,
        y: topInset + usableHeight * (1 - normalized * 0.82)
      )
    }
  }

  private func linePath(points: [CGPoint]) -> Path {
    Path { path in
      guard let first = points.first else { return }
      path.move(to: first)
      for index in points.indices.dropFirst() {
        let previous = points[index - 1]
        let current = points[index]
        let midpoint = CGPoint(x: (previous.x + current.x) / 2, y: (previous.y + current.y) / 2)
        path.addQuadCurve(to: midpoint, control: previous)
        path.addQuadCurve(to: current, control: current)
      }
    }
  }

  private func areaPath(points: [CGPoint], size: CGSize) -> Path {
    var path = linePath(points: points)
    guard let first = points.first, let last = points.last else { return path }
    path.addLine(to: CGPoint(x: last.x, y: size.height))
    path.addLine(to: CGPoint(x: first.x, y: size.height))
    path.closeSubpath()
    return path
  }

  private func peakAnnotation(in points: [CGPoint]) -> (point: CGPoint, value: Int)? {
    guard let maximum = values.max(), maximum > 0,
          let index = values.firstIndex(of: maximum),
          points.indices.contains(index)
    else {
      return nil
    }
    return (points[index], maximum)
  }
}

private struct AnnualMomentCard: View {
  let record: GrowthRecord

  var body: some View {
    HStack(spacing: 10) {
      VStack(alignment: .leading, spacing: 4) {
        Text(momentTitle)
          .font(ShiguangTheme.Typography.label)
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .lineLimit(1)
        Text(TimelineDatePresentation.fullDate(record.createdAt))
          .font(ShiguangTheme.Typography.caption)
          .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
          .lineLimit(1)
      }
      .frame(width: 84, alignment: .leading)

      thumbnail
        .frame(width: 58, height: 58)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
    .padding(10)
    .frame(width: 172, height: 78)
    .background(ShiguangTheme.Warm.paper)
    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
  }

  private var momentTitle: String {
    record.title
      ?? (record.userVisibleTags.first.map { "\($0)·\(record.kind.displayName)" }
        ?? record.kind.displayName)
  }

  @ViewBuilder
  private var thumbnail: some View {
    if let url = record.mediaURLs.first {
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
          placeholder
        }
      }
    } else {
      placeholder
    }
  }

  private var placeholder: some View {
    ZStack {
      ShiguangTheme.Warm.accentSoft
      Image(systemName: record.kind.iconName)
        .foregroundStyle(ShiguangTheme.Warm.accentPressed)
    }
  }
}

private extension GrowthRecordKind {
  var displayName: String {
    switch self {
    case .text, .journal: "第一次记录"
    case .photo: "第一次照片"
    case .video: "第一次视频"
    case .audio: "第一次声音"
    case .imported: "第一次导入"
    }
  }

  var iconName: String {
    switch self {
    case .photo, .video: "photo"
    case .audio: "mic.fill"
    case .imported: "arrow.right.to.line"
    case .text, .journal: "note.text"
    }
  }
}
