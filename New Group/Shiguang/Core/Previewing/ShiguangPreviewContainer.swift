import SwiftUI

enum ShiguangPreviewDevice {
  /// Logical portrait viewport for iPhone 15 Pro.
  static let iPhone15Pro = CGSize(width: 393, height: 852)
}

struct ShiguangPreviewContainer<Content: View>: View {
  let colorScheme: ColorScheme
  @ViewBuilder private let content: () -> Content

  init(
    colorScheme: ColorScheme = .light,
    @ViewBuilder content: @escaping () -> Content
  ) {
    self.colorScheme = colorScheme
    self.content = content
  }

  var body: some View {
    content()
      .frame(
        width: ShiguangPreviewDevice.iPhone15Pro.width,
        height: ShiguangPreviewDevice.iPhone15Pro.height
      )
      .clipped()
      .environment(\.locale, Locale(identifier: "zh_Hans_CN"))
      .environment(\.calendar, ShiguangPreviewFixtures.calendar)
      .environment(\.timeZone, ShiguangPreviewFixtures.timeZone)
      .environment(\.dynamicTypeSize, .large)
      .preferredColorScheme(colorScheme)
  }
}
