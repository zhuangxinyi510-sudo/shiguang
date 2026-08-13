import SwiftUI

// Hallmark · component: particle planet · genre: atmospheric · theme: Shiguang Night
// states: default · dragging · selected · filtered · empty · reduced-motion
// Hallmark · pre-emit critique: P5 H4 E5 S5 R5 V5
struct ParticlePlanetView: View {
  let graph: MemoryPlanetGraph
  @Binding var selectedNodeID: String?
  let showsLabels: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
  @State private var camera = MemoryPlanetCamera(yaw: -0.32, pitch: 0.12, zoom: 1)
  @GestureState private var dragTranslation = CGSize.zero

  private let layout: MemoryPlanetLayout

  init(
    graph: MemoryPlanetGraph,
    selectedNodeID: Binding<String?>,
    showsLabels: Bool = true
  ) {
    self.graph = graph
    _selectedNodeID = selectedNodeID
    self.showsLabels = showsLabels
    layout = MemoryPlanetLayout(graph: graph, ambientCount: 220)
  }

  var body: some View {
    SwiftUI.TimelineView(
      .animation(
        minimumInterval: 1 / 30,
        paused: freezesAmbientMotion
      )
    ) { timeline in
      GeometryReader { proxy in
        let currentCamera = renderingCamera(at: timeline.date)
        let projections = projectedParticles(camera: currentCamera, size: proxy.size)

        ZStack {
          Canvas(rendersAsynchronously: true) { context, size in
            drawSphere(in: &context, size: size)
            drawEdges(in: &context, projections: projections)
            drawParticles(in: &context, projections: projections)
          }
          .accessibilityHidden(true)

          semanticNodeOverlay(projections: projections)
        }
        .contentShape(Circle())
        .gesture(rotationGesture)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("成长星球，\(graph.recordNodes.count)条记录")
        .accessibilityValue(orientationDescription(for: currentCamera))
        .accessibilityHint("上下轻扫旋转星球，轻点星星查看关联")
        .accessibilityAdjustableAction { direction in
          adjustCamera(direction)
        }
        .accessibilityIdentifier("planet.scene")
      }
    }
    .aspectRatio(1, contentMode: .fit)
  }

  private var freezesAmbientMotion: Bool {
    reduceMotion
      || voiceOverEnabled
      || ProcessInfo.processInfo.arguments.contains("-ui-testing")
  }

  private var rotationGesture: some Gesture {
    DragGesture(minimumDistance: 2)
      .updating($dragTranslation) { value, state, _ in
        state = value.translation
      }
      .onEnded { value in
        camera = camera.applyingDrag(
          width: value.translation.width,
          height: value.translation.height
        )
      }
  }

  private func renderingCamera(at date: Date) -> MemoryPlanetCamera {
    let dragged = camera.applyingDrag(
      width: dragTranslation.width,
      height: dragTranslation.height
    )
    return MemoryPlanetCamera(
      yaw: dragged.ambientYaw(
        at: date.timeIntervalSinceReferenceDate,
        reduceMotion: freezesAmbientMotion
      ),
      pitch: dragged.pitch,
      zoom: dragged.zoom
    )
  }

  private func adjustCamera(_ direction: AccessibilityAdjustmentDirection) {
    let yawStep = direction == .increment ? 0.18 : -0.18
    camera = MemoryPlanetCamera(
      yaw: camera.yaw + yawStep,
      pitch: camera.pitch,
      zoom: camera.zoom
    )
  }

  private func projectedParticles(
    camera: MemoryPlanetCamera,
    size: CGSize
  ) -> [String: ProjectedParticle] {
    Dictionary(
      uniqueKeysWithValues: layout.particles.map { particle in
        (
          particle.id,
          ProjectedParticle(
            particle: particle,
            projection: camera.project(particle.position, in: size)
          )
        )
      }
    )
  }

  private func drawSphere(in context: inout GraphicsContext, size: CGSize) {
    let diameter = min(size.width, size.height) * 0.9
    let rect = CGRect(
      x: (size.width - diameter) / 2,
      y: (size.height - diameter) / 2,
      width: diameter,
      height: diameter
    )
    context.fill(
      Path(ellipseIn: rect.insetBy(dx: -8, dy: -8)),
      with: .color(ShiguangTheme.Night.planetHalo)
    )
    context.fill(
      Path(ellipseIn: rect),
      with: .radialGradient(
        Gradient(colors: [
          ShiguangTheme.Night.planetSphereCenter,
          ShiguangTheme.Night.planetSphereEdge,
        ]),
        center: CGPoint(x: rect.midX - (diameter * 0.14), y: rect.midY - (diameter * 0.18)),
        startRadius: 2,
        endRadius: diameter * 0.62
      )
    )
    context.stroke(
      Path(ellipseIn: rect.insetBy(dx: 1, dy: 1)),
      with: .color(ShiguangTheme.Night.planetRim),
      lineWidth: 1
    )
  }

  private func drawEdges(
    in context: inout GraphicsContext,
    projections: [String: ProjectedParticle]
  ) {
    for edge in layout.edges {
      guard
        let from = projections[edge.fromID],
        let to = projections[edge.toID],
        from.projection.depth > -0.62,
        to.projection.depth > -0.62
      else { continue }

      var path = Path()
      path.move(to: from.projection.point)
      path.addLine(to: to.projection.point)
      let depth = max(0.14, min(0.48, (from.projection.scale + to.projection.scale) * 0.2))
      context.stroke(
        path,
        with: .color(ShiguangTheme.Night.planetEdge.opacity(depth)),
        lineWidth: 0.8
      )
    }
  }

  private func drawParticles(
    in context: inout GraphicsContext,
    projections: [String: ProjectedParticle]
  ) {
    for item in projections.values.sorted(by: { $0.projection.depth < $1.projection.depth }) {
      let particle = item.particle
      let projection = item.projection
      guard projection.depth > -0.94 else { continue }
      let depthOpacity = 0.24 + (0.76 * max(0, (projection.depth + 1) / 2))
      let radius = max(0.7, particle.size * projection.scale)
      let minimumOpacity: Double = switch particle.kind {
      case .record: 0.78
      case .anchor: 0.86
      case .ambient(let isStar): isStar ? 0.42 : 0
      }
      let color = particleColor(particle)
        .opacity(max(minimumOpacity, depthOpacity * particle.energy))

      if particle.kind == .record || particle.kind == .anchor {
        context.fill(
          starPath(center: projection.point, radius: radius * 2.35),
          with: .color(ShiguangTheme.Night.planetSelectionHalo.opacity(0.32))
        )
      }

      switch particle.kind {
      case .ambient(let isStar) where isStar:
        context.fill(starPath(center: projection.point, radius: radius), with: .color(color))
      case .ambient:
        let rect = CGRect(
          x: projection.point.x - radius,
          y: projection.point.y - radius,
          width: radius * 2,
          height: radius * 2
        )
        context.fill(Path(ellipseIn: rect), with: .color(color))
      case .record, .anchor:
        context.fill(starPath(center: projection.point, radius: radius), with: .color(color))
      }
    }
  }

  private func particleColor(_ particle: MemoryPlanetParticle) -> Color {
    switch particle.kind {
    case .ambient(let isStar):
      isStar ? ShiguangTheme.Night.planetStar : ShiguangTheme.Night.planetDust
    case .record:
      ShiguangTheme.Night.planetStar
    case .anchor:
      ShiguangTheme.Night.planetAnchor
    }
  }

  private func starPath(center: CGPoint, radius: CGFloat) -> Path {
    var path = Path()
    let innerRadius = radius * 0.44
    for index in 0..<10 {
      let angle = (-CGFloat.pi / 2) + (CGFloat(index) * CGFloat.pi / 5)
      let currentRadius = index.isMultiple(of: 2) ? radius : innerRadius
      let point = CGPoint(
        x: center.x + (cos(angle) * currentRadius),
        y: center.y + (sin(angle) * currentRadius)
      )
      index == 0 ? path.move(to: point) : path.addLine(to: point)
    }
    path.closeSubpath()
    return path
  }

  @ViewBuilder
  private func semanticNodeOverlay(
    projections: [String: ProjectedParticle]
  ) -> some View {
    ForEach(graph.nodes) { node in
      if let item = projections[node.id], item.projection.depth > -0.62 {
        ZStack {
          if showsLabels {
            Text(node.label)
              .font(.system(size: 9, weight: .medium))
              .foregroundStyle(ShiguangTheme.Night.planetStar)
              .lineLimit(1)
              .minimumScaleFactor(0.72)
              .frame(maxWidth: 96)
              .shadow(color: ShiguangTheme.Night.canvasDeep, radius: 2, y: 1)
              .position(
                x: item.projection.point.x,
                y: max(10, item.projection.point.y - 23)
              )
              .allowsHitTesting(false)
              .accessibilityIdentifier("planet.nodeText.\(node.id)")
          }

          Button {
            selectedNodeID = node.id
          } label: {
            Color.clear
              .frame(
                width: ShiguangTheme.Size.minimumTap,
                height: ShiguangTheme.Size.minimumTap
              )
              .contentShape(Circle())
          }
          .buttonStyle(.plain)
          .position(item.projection.point)
          .accessibilityLabel(nodeAccessibilityLabel(node))
          .accessibilityAddTraits(selectedNodeID == node.id ? .isSelected : [])
          .accessibilityIdentifier("planet.node.\(node.id)")
        }
      }
    }
  }

  private func nodeAccessibilityLabel(_ node: MemoryPlanetNode) -> String {
    [node.label, node.detail]
      .compactMap { $0 }
      .filter { !$0.isEmpty }
      .joined(separator: "，")
  }

  private func orientationDescription(for camera: MemoryPlanetCamera) -> String {
    let horizontal = camera.yaw >= 0 ? "向右" : "向左"
    let vertical = camera.pitch >= 0 ? "向上" : "向下"
    return "朝向\(horizontal)\(vertical)"
  }
}

private struct ProjectedParticle {
  let particle: MemoryPlanetParticle
  let projection: MemoryPlanetProjection
}
