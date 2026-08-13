import SwiftUI

// Hallmark · pre-emit critique: P5 H5 E5 S5 R5 V4
struct MeasurementRuler: View {
  @Binding var value: Double
  let range: ClosedRange<Double>
  let step: Double
  let majorInterval: Double
  let accessibilityLabel: String
  let accessibilityIdentifier: String

  @State private var dragStartValue: Double?

  private let pointsPerUnit: CGFloat = 8

  var body: some View {
    GeometryReader { proxy in
      ZStack(alignment: .top) {
        ForEach(tickRange, id: \.self) { index in
          let tickValue = range.lowerBound + Double(index) * step
          let x = proxy.size.width / 2
            + CGFloat(tickValue - value) * pointsPerUnit

          if (-28...proxy.size.width + 28).contains(x) {
            VStack(spacing: 3) {
              Rectangle()
                .fill(ShiguangTheme.Warm.tertiaryInk.opacity(isMajor(index) ? 0.9 : 0.55))
                .frame(width: isMajor(index) ? 1.4 : 0.8, height: isMajor(index) ? 17 : 10)

              if isMajor(index) {
                Text(formattedTick(tickValue))
                  .font(ShiguangTheme.Typography.caption)
                  .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
              }
            }
            .position(x: x, y: 22)
          }
        }

        Rectangle()
          .fill(ShiguangTheme.Warm.accentPressed)
          .frame(width: 2, height: 28)
          .position(x: proxy.size.width / 2, y: 14)
      }
      .contentShape(Rectangle())
      .gesture(
        DragGesture(minimumDistance: 0)
          .onChanged { gesture in
            if dragStartValue == nil {
              dragStartValue = value
            }
            let start = dragStartValue ?? value
            let raw = start - Double(gesture.translation.width / pointsPerUnit)
            value = clampedAndRounded(raw)
          }
          .onEnded { _ in dragStartValue = nil }
      )
    }
    .frame(height: 52)
    .accessibilityRepresentation {
      Slider(value: $value, in: range, step: step)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(formattedValue)
        .accessibilityIdentifier(accessibilityIdentifier)
    }
  }

  private var tickRange: Range<Int> {
    let count = Int(((range.upperBound - range.lowerBound) / step).rounded(.down))
    return 0..<(count + 1)
  }

  private var formattedValue: String {
    value.formatted(.number.precision(.fractionLength(step < 1 ? 1 : 0)))
  }

  private func isMajor(_ index: Int) -> Bool {
    let tickValue = range.lowerBound + Double(index) * step
    let quotient = tickValue / majorInterval
    return abs(quotient - quotient.rounded()) < 0.000_001
  }

  private func formattedTick(_ value: Double) -> String {
    value.formatted(.number.precision(.fractionLength(0)))
  }

  private func clampedAndRounded(_ candidate: Double) -> Double {
    let clamped = min(max(candidate, range.lowerBound), range.upperBound)
    let steps = ((clamped - range.lowerBound) / step).rounded()
    return range.lowerBound + steps * step
  }
}
