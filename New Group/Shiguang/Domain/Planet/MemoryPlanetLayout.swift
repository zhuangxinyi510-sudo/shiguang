import CoreGraphics
import Foundation

struct PlanetVector3: Equatable, Sendable {
  let x: Double
  let y: Double
  let z: Double

  static let zero = PlanetVector3(x: 0, y: 0, z: 0)

  var isFinite: Bool {
    x.isFinite && y.isFinite && z.isFinite
  }

  var length: Double {
    sqrt((x * x) + (y * y) + (z * z))
  }

  static func + (lhs: Self, rhs: Self) -> Self {
    Self(x: lhs.x + rhs.x, y: lhs.y + rhs.y, z: lhs.z + rhs.z)
  }

  static func / (lhs: Self, rhs: Double) -> Self {
    guard rhs != 0 else { return .zero }
    return Self(x: lhs.x / rhs, y: lhs.y / rhs, z: lhs.z / rhs)
  }
}

enum MemoryPlanetParticleKind: Equatable, Sendable {
  case ambient(isStar: Bool)
  case record
  case anchor
}

struct MemoryPlanetParticle: Equatable, Identifiable, Sendable {
  let id: String
  let position: PlanetVector3
  let size: Double
  let energy: Double
  let kind: MemoryPlanetParticleKind
}

struct MemoryPlanetLayout: Equatable, Sendable {
  let particles: [MemoryPlanetParticle]
  let edges: [MemoryPlanetEdge]

  init(
    graph: MemoryPlanetGraph,
    ambientCount: Int = 180,
    seed: UInt64 = 0x5348494755414E47
  ) {
    let ambientCount = max(0, ambientCount)
    var generator = SplitMix64(state: seed)
    let goldenAngle = Double.pi * (3 - sqrt(5.0))
    let phase = generator.nextUnit() * Double.pi * 2
    let ambient = (0..<ambientCount).map { index in
      let y = 1 - (2 * (Double(index) + 0.5) / Double(max(1, ambientCount)))
      let planarRadius = sqrt(max(0, 1 - (y * y)))
      let angle = (goldenAngle * Double(index)) + phase
      let radius = 0.97 + (generator.nextUnit() * 0.06)
      return MemoryPlanetParticle(
        id: "ambient.\(index)",
        position: PlanetVector3(
          x: cos(angle) * planarRadius * radius,
          y: y * radius,
          z: sin(angle) * planarRadius * radius
        ),
        size: 0.7 + (generator.nextUnit() * 1.5),
        energy: 0.2 + (generator.nextUnit() * 0.42),
        kind: .ambient(isStar: index.isMultiple(of: 7))
      )
    }
    let semantic = graph.nodes.sorted { $0.id < $1.id }.map { node in
      let point = Self.semanticPosition(for: node.id, seed: seed)
      return MemoryPlanetParticle(
        id: node.id,
        position: point,
        size: node.kind == .record ? 5.2 : 7.4,
        energy: node.kind == .record ? 0.82 : 1,
        kind: node.kind == .record ? .record : .anchor
      )
    }
    particles = ambient + semantic
    edges = graph.edges
  }

  private static func semanticPosition(for id: String, seed: UInt64) -> PlanetVector3 {
    var generator = SplitMix64(state: stableHash(id) ^ seed)
    let y = (generator.nextUnit() * 1.7) - 0.85
    let angle = generator.nextUnit() * Double.pi * 2
    let planarRadius = sqrt(max(0, 1 - (y * y)))
    let radius = 0.96 + (generator.nextUnit() * 0.035)
    return PlanetVector3(
      x: cos(angle) * planarRadius * radius,
      y: y * radius,
      z: sin(angle) * planarRadius * radius
    )
  }

  private static func stableHash(_ value: String) -> UInt64 {
    value.utf8.reduce(UInt64(0xcbf29ce484222325)) { hash, byte in
      (hash ^ UInt64(byte)) &* 0x100000001b3
    }
  }
}

struct MemoryPlanetProjection: Equatable, Sendable {
  let point: CGPoint
  let depth: Double
  let scale: Double

  var isFinite: Bool {
    point.x.isFinite && point.y.isFinite && depth.isFinite && scale.isFinite
  }
}

struct MemoryPlanetCamera: Equatable, Sendable {
  let yaw: Double
  let pitch: Double
  let zoom: Double

  func applyingDrag(width: Double, height: Double) -> Self {
    guard width.isFinite, height.isFinite else { return self }
    let sensitivity = 0.008
    return Self(
      yaw: Self.normalizedAngle(yaw + (width * sensitivity)),
      pitch: min(.pi / 3, max(-.pi / 3, pitch - (height * sensitivity))),
      zoom: zoom
    )
  }

  func ambientYaw(at seconds: TimeInterval, reduceMotion: Bool) -> Double {
    guard !reduceMotion, seconds.isFinite else { return yaw }
    return Self.normalizedAngle(yaw + (seconds * 0.018))
  }

  func project(_ position: PlanetVector3, in viewport: CGSize) -> MemoryPlanetProjection {
    let safeWidth = max(0, viewport.width.isFinite ? viewport.width : 0)
    let safeHeight = max(0, viewport.height.isFinite ? viewport.height : 0)
    let yawCos = cos(yaw)
    let yawSin = sin(yaw)
    let x1 = (position.x * yawCos) + (position.z * yawSin)
    let z1 = (-position.x * yawSin) + (position.z * yawCos)
    let pitchCos = cos(pitch)
    let pitchSin = sin(pitch)
    let y2 = (position.y * pitchCos) - (z1 * pitchSin)
    let z2 = (position.y * pitchSin) + (z1 * pitchCos)
    let depthUnit = min(1, max(0, (z2 + 1) / 2))
    let perspective = 0.72 + (depthUnit * 0.34)
    let radius = min(safeWidth, safeHeight) * 0.43 * min(1.35, max(0.72, zoom))
    return MemoryPlanetProjection(
      point: CGPoint(
        x: (safeWidth / 2) + (x1 * radius * perspective),
        y: (safeHeight / 2) - (y2 * radius * perspective)
      ),
      depth: z2,
      scale: 0.58 + (depthUnit * 0.55)
    )
  }

  private static func normalizedAngle(_ angle: Double) -> Double {
    atan2(sin(angle), cos(angle))
  }
}

private struct SplitMix64 {
  var state: UInt64

  mutating func next() -> UInt64 {
    state &+= 0x9e3779b97f4a7c15
    var value = state
    value = (value ^ (value >> 30)) &* 0xbf58476d1ce4e5b9
    value = (value ^ (value >> 27)) &* 0x94d049bb133111eb
    return value ^ (value >> 31)
  }

  mutating func nextUnit() -> Double {
    Double(next() >> 11) / Double(1 << 53)
  }
}
