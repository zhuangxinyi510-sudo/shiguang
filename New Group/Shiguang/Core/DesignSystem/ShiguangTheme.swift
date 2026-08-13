import SwiftUI

// Hallmark · pre-emit critique: P5 H4 E5 S5 R5 V4
// Measured from the supplied 508 / 551 / 619 reference boards.
// Warm and night surfaces intentionally remain separate semantic families.
enum ShiguangTheme {
  enum Brand {
    /// Sampled from the timeline nodes in `551shots_so 1.png`.
    static let sunlight = Color(red: 1.000, green: 0.796, blue: 0.157)
    static let sunlightPressed = Color(red: 0.965, green: 0.690, blue: 0.075)
    static let violet = Color(red: 0.525, green: 0.427, blue: 0.918)
    static let onChromatic = Color.white
    static let destructive = Color(red: 0.780, green: 0.180, blue: 0.180)

    static let journal = Color(red: 0.306, green: 0.620, blue: 0.965)
    static let audio = Color(red: 1.000, green: 0.718, blue: 0.000)
    static let media = Color(red: 0.933, green: 0.259, blue: 0.506)
    static let platformImport = Color(red: 0.604, green: 0.333, blue: 0.941)
  }

  enum Warm {
    /// Dominant record-system surface, measured near #FFFBF3.
    static let canvas = Color(red: 1.000, green: 0.984, blue: 0.953)
    static let canvasRaised = Color(red: 1.000, green: 0.992, blue: 0.976)
    static let paper = Color.white
    static let controlFill = Color(red: 0.953, green: 0.953, blue: 0.953)
    static let reportChrome = Color(red: 0.804, green: 0.765, blue: 0.635)
    static let reportCard = Color(red: 0.992, green: 0.992, blue: 0.992)

    static let ink = Color(red: 0.145, green: 0.141, blue: 0.129)
    static let secondaryInk = Color(red: 0.455, green: 0.443, blue: 0.416)
    static let tertiaryInk = Color(red: 0.741, green: 0.741, blue: 0.741)
    static let rule = Color(red: 0.914, green: 0.902, blue: 0.871)

    static let accent = Brand.sunlight
    static let accentPressed = Brand.sunlightPressed
    static let accentSoft = Color(red: 1.000, green: 0.945, blue: 0.769)
    static let heatLow = Color(red: 1.000, green: 0.925, blue: 0.806)
    static let heatMedium = Color(red: 1.000, green: 0.804, blue: 0.514)
    static let chartFill = Color(red: 1.000, green: 0.842, blue: 0.313)
    static let timelineRail = Color(red: 1.000, green: 0.882, blue: 0.525)

    static let shadow = Color.black.opacity(0.075)
    static let faintShadow = Color.black.opacity(0.045)
  }

  enum Night {
    /// Deep-blue planet surfaces are deliberately not aliases of warm surfaces.
    static let canvas = Color(red: 0.027, green: 0.063, blue: 0.165)
    static let canvasDeep = Color(red: 0.016, green: 0.035, blue: 0.106)
    static let surface = Color(red: 0.063, green: 0.106, blue: 0.255)
    static let surfaceRaised = Color(red: 0.090, green: 0.137, blue: 0.302)

    static let ink = Color(red: 1.000, green: 0.973, blue: 0.878)
    static let secondaryInk = Color(red: 0.745, green: 0.765, blue: 0.847)
    static let rule = Color.white.opacity(0.14)

    static let accent = Brand.sunlight
    static let accentGlow = Brand.sunlight.opacity(0.42)
    static let violetGlow = Brand.violet.opacity(0.48)

    static let planetSphereCenter = Color(red: 0.067, green: 0.063, blue: 0.224)
    static let planetSphereEdge = Color(red: 0.012, green: 0.024, blue: 0.094)
    static let planetRim = Color(red: 0.875, green: 0.792, blue: 0.470).opacity(0.34)
    static let planetHalo = Brand.sunlight.opacity(0.055)
    static let planetDust = Color(red: 0.753, green: 0.765, blue: 0.925)
    static let planetStar = Color(red: 1.000, green: 0.949, blue: 0.745)
    static let planetAnchor = Color(red: 1.000, green: 0.792, blue: 0.310)
    static let planetEdge = Color(red: 0.953, green: 0.879, blue: 0.612)
    static let planetSelectionHalo = Brand.sunlight
  }

  enum Typography {
    static let navigationTitle = Font.system(size: 20, weight: .semibold)
    static let sectionTitle = Font.system(size: 18, weight: .semibold)
    static let metric = Font.system(size: 28, weight: .semibold)
    static let timelineTitle = Font.system(size: 18, weight: .semibold)
    static let body = Font.system(size: 16, weight: .regular)
    static let bodyEmphasized = Font.system(size: 16, weight: .medium)
    static let callout = Font.system(size: 14, weight: .regular)
    static let label = Font.system(size: 14, weight: .medium)
    static let caption = Font.system(size: 12, weight: .regular)
  }

  /// A measured 4-point scale. Components consume semantic aliases below.
  enum Spacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let page: CGFloat = 20
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 40
  }

  enum Radius {
    static let small: CGFloat = 8
    static let audio: CGFloat = 18
    static let control: CGFloat = 20
    static let card: CGFloat = 24
    static let planetEntry: CGFloat = 34
    static let round: CGFloat = 999
  }

  enum Size {
    static let minimumTap: CGFloat = 44
    static let topBar: CGFloat = 56
    static let topBarIcon: CGFloat = 46
    static let recordTypeIcon: CGFloat = 42
    static let timelineMarkerColumn: CGFloat = 24
    static let timelineDot: CGFloat = 12
    static let audioCompact: CGFloat = 40
    static let planetEntry: CGFloat = 68
  }

  enum Motion {
    static let quick = Animation.easeOut(duration: 0.16)
    static let standard = Animation.easeInOut(duration: 0.24)
  }
}
