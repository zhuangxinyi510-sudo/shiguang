import SwiftUI

enum ShiguangTimelineMarkerPosition {
  case first
  case middle
  case last
  case only

  fileprivate var showsRailAbove: Bool {
    self == .middle || self == .last
  }

  fileprivate var showsRailBelow: Bool {
    self == .first || self == .middle
  }
}

struct ShiguangTimelineMarker: View {
  var position: ShiguangTimelineMarkerPosition = .middle
  var isEmphasized = false

  var body: some View {
    GeometryReader { proxy in
      let midpoint = proxy.size.height / 2

      ZStack {
        if position.showsRailAbove {
          rail
            .frame(height: max(0, midpoint - ShiguangTheme.Size.timelineDot / 2))
            .position(
              x: proxy.size.width / 2,
              y: max(0, midpoint - ShiguangTheme.Size.timelineDot / 2) / 2
            )
        }

        if position.showsRailBelow {
          rail
            .frame(height: max(0, midpoint - ShiguangTheme.Size.timelineDot / 2))
            .position(
              x: proxy.size.width / 2,
              y: midpoint + ShiguangTheme.Size.timelineDot / 2
                + max(0, midpoint - ShiguangTheme.Size.timelineDot / 2) / 2
            )
        }

        Circle()
          .fill(ShiguangTheme.Warm.accent)
          .frame(
            width: ShiguangTheme.Size.timelineDot,
            height: ShiguangTheme.Size.timelineDot
          )
          .overlay {
            if isEmphasized {
              Circle()
                .stroke(ShiguangTheme.Warm.accentSoft, lineWidth: 3)
            }
          }
          .position(x: proxy.size.width / 2, y: midpoint)
      }
    }
    .frame(width: ShiguangTheme.Size.timelineMarkerColumn)
    .accessibilityHidden(true)
  }

  private var rail: some View {
    Capsule()
      .fill(ShiguangTheme.Warm.timelineRail)
      .frame(width: 2)
  }
}
