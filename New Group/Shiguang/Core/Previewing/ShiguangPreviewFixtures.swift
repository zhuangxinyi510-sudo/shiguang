import Foundation
import SwiftUI

enum ShiguangPreviewFixtures {
  static let timeZone = TimeZone(identifier: "Asia/Shanghai")!

  static var calendar: Calendar {
    var value = Calendar(identifier: .gregorian)
    value.locale = Locale(identifier: "zh_Hans_CN")
    value.timeZone = timeZone
    return value
  }

  static let timelineAge = "4个月17天"
  static let timelineDate = "2024年3月17日"
  static let journalExcerpt = "我拿巧克力逗他玩，他眼睛直勾勾看着我。"
  static let compactAudioDuration = "42秒"
  static let playerElapsed = "00:00:00"
  static let playerDuration = "00:01:02"
}

/// Preview-only stand-in. This is intentionally named and rendered as a
/// placeholder; it is not a claim to replace the supplied planet brand asset.
struct ShiguangPreviewPlanetPlaceholder: View {
  var body: some View {
    ZStack {
      Circle()
        .fill(
          LinearGradient(
            colors: [
              ShiguangTheme.Brand.violet.opacity(0.72),
              ShiguangTheme.Brand.violet,
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          )
        )

      Text("资产")
        .font(.system(size: 11, weight: .bold))
        .foregroundStyle(ShiguangTheme.Brand.onChromatic.opacity(0.9))
    }
    .overlay {
      Circle()
        .stroke(ShiguangTheme.Brand.onChromatic.opacity(0.32), lineWidth: 1)
    }
  }
}
