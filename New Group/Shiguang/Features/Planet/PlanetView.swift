// Hallmark · component: liquid-glass record popup · genre: atmospheric · theme: Shiguang Night
// states: closed · open · media · text-only · backdrop-dismiss · button-close · reduced-motion
// contrast: pass · Hallmark pre-emit critique: P5 H5 E5 S5 R5 V4
import SwiftUI

struct PlanetView: View {
  @ObservedObject var viewModel: TimelineViewModel

  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var scope = MemoryPlanetScope.all
  @State private var selectedNodeID: String?
  @State private var selectedRecord: GrowthRecord?
  @State private var showsNodeLabels = true

  private var records: [GrowthRecord] {
    viewModel.records
  }

  private var graph: MemoryPlanetGraph {
    MemoryPlanetGraph(records: records, scope: scope)
  }

  var body: some View {
    ZStack(alignment: .bottom) {
      ShiguangTheme.Night.canvas.ignoresSafeArea()

      VStack(spacing: ShiguangTheme.Spacing.sm) {
        topBar
        filterBar
        planetOptions

        ParticlePlanetView(
          graph: graph,
          selectedNodeID: $selectedNodeID,
          showsLabels: showsNodeLabels
        )
        .id(scope)
        .frame(maxHeight: 390)
        .padding(.horizontal, ShiguangTheme.Spacing.sm)

        inspection
          .frame(minHeight: 58, alignment: .top)

        Spacer(minLength: ShiguangTheme.Spacing.xs)
      }

      if let selectedRecord {
        recordOverlay(selectedRecord)
      }
    }
    .onChange(of: scope) { _, _ in
      selectedNodeID = nil
      selectedRecord = nil
    }
    .onChange(of: selectedNodeID) { _, nodeID in
      guard
        let nodeID,
        let recordID = graph.nodes.first(where: { $0.id == nodeID })?.recordID
      else { return }
      selectedRecord = records.first { $0.id == recordID }
    }
  }

  private var topBar: some View {
    HStack {
      Button { dismiss() } label: {
        Image(systemName: "xmark")
          .font(.system(size: 13, weight: .medium))
          .foregroundStyle(ShiguangTheme.Night.secondaryInk)
          .frame(
            width: ShiguangTheme.Size.minimumTap,
            height: ShiguangTheme.Size.minimumTap
          )
      }
      .accessibilityLabel("关闭")

      Spacer()

      Text("成长星球")
        .font(ShiguangTheme.Typography.navigationTitle)
        .foregroundStyle(ShiguangTheme.Night.ink)

      Spacer()

      Text("\(records.count)颗星")
        .font(ShiguangTheme.Typography.caption)
        .foregroundStyle(ShiguangTheme.Night.secondaryInk)
        .frame(minWidth: ShiguangTheme.Size.minimumTap, alignment: .trailing)
    }
    .padding(.horizontal, ShiguangTheme.Spacing.page)
    .frame(height: ShiguangTheme.Size.topBar)
  }

  private var filterBar: some View {
    HStack(spacing: ShiguangTheme.Spacing.xs) {
      ForEach(MemoryPlanetScope.allCases, id: \.self) { value in
        Button {
          scope = value
        } label: {
          Text(value.title)
            .font(ShiguangTheme.Typography.caption)
            .foregroundStyle(
              scope == value
                ? ShiguangTheme.Night.canvas
                : ShiguangTheme.Night.ink
            )
            .padding(.horizontal, ShiguangTheme.Spacing.sm)
            .frame(minHeight: 36)
            .background(
              scope == value
                ? ShiguangTheme.Night.accent
                : ShiguangTheme.Night.surface
            )
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(scope == value ? .isSelected : [])
        .accessibilityIdentifier("planet.filter.\(value.rawValue)")
      }
    }
  }

  private var planetOptions: some View {
    HStack(spacing: ShiguangTheme.Spacing.sm) {
      if scope != .all {
        Text("\(scope.title)关联 · \(graph.recordNodes.count)条记录")
          .font(ShiguangTheme.Typography.caption)
          .foregroundStyle(ShiguangTheme.Night.secondaryInk)
          .accessibilityIdentifier("planet.scopeSummary")
      }

      Spacer(minLength: 0)

      Button {
        showsNodeLabels.toggle()
      } label: {
        Label(
          showsNodeLabels ? "隐藏文字" : "显示文字",
          systemImage: showsNodeLabels ? "text.bubble.fill" : "text.bubble"
        )
        .font(ShiguangTheme.Typography.caption)
        .foregroundStyle(ShiguangTheme.Night.ink)
        .padding(.horizontal, ShiguangTheme.Spacing.sm)
        .frame(minHeight: 34)
        .background(ShiguangTheme.Night.surface.opacity(0.9), in: Capsule())
        .overlay {
          Capsule()
            .stroke(ShiguangTheme.Night.planetRim.opacity(0.55), lineWidth: 0.7)
        }
      }
      .buttonStyle(.plain)
      .accessibilityIdentifier("planet.labels.toggle")
    }
    .padding(.horizontal, ShiguangTheme.Spacing.page)
    .frame(height: 36)
  }

  private func recordOverlay(_ record: GrowthRecord) -> some View {
    ZStack(alignment: .bottom) {
      Color.black.opacity(0.12)
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { closeSelectedRecord() }
        .accessibilityHidden(true)

      PlanetRecordPopup(record: record) {
        closeSelectedRecord()
      }
      .frame(maxHeight: 340)
      .padding(.horizontal, 20)
      .padding(.bottom, 24)
      .transition(recordTransition)
    }
    .animation(recordAnimation, value: selectedRecord?.id)
  }

  private var recordTransition: AnyTransition {
    reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity)
  }

  private var recordAnimation: Animation {
    reduceMotion ? .linear(duration: 0.12) : .easeOut(duration: 0.2)
  }

  private func closeSelectedRecord() {
    selectedRecord = nil
    selectedNodeID = nil
  }

  @ViewBuilder
  private var inspection: some View {
    if let selectedNode, selectedNode.kind != .record {
      VStack(spacing: ShiguangTheme.Spacing.xxs) {
        Text(selectedNode.label)
          .font(ShiguangTheme.Typography.label)
          .foregroundStyle(ShiguangTheme.Night.ink)
          .lineLimit(2)
          .multilineTextAlignment(.center)

        Text(selectedNodeDescription(selectedNode))
          .font(ShiguangTheme.Typography.caption)
          .foregroundStyle(ShiguangTheme.Night.secondaryInk)
      }
      .padding(.horizontal, ShiguangTheme.Spacing.page)
      .accessibilityElement(children: .combine)
      .accessibilityIdentifier("planet.selection")
    } else if graph.nodes.isEmpty {
      Text(emptyMessage)
        .font(ShiguangTheme.Typography.callout)
        .foregroundStyle(ShiguangTheme.Night.secondaryInk)
        .multilineTextAlignment(.center)
        .padding(.horizontal, ShiguangTheme.Spacing.page)
        .accessibilityIdentifier("planet.empty")
    } else {
      Label("拖动旋转星球，轻点星星查看关联", systemImage: "hand.draw")
        .font(ShiguangTheme.Typography.callout)
        .foregroundStyle(ShiguangTheme.Night.secondaryInk)
    }
  }

  private var selectedNode: MemoryPlanetNode? {
    graph.nodes.first { $0.id == selectedNodeID }
  }

  private var emptyMessage: String {
    switch scope {
    case .mood:
      "暂无显式心情标签，记录时添加心情后会在这里连成星图。"
    case .topic:
      "暂无成长标签，记录时添加标签后会在这里形成主题星图。"
    case .family:
      "暂无记录来源，补充家庭成员后会在这里形成家人星图。"
    case .all:
      "还没有成长记录。"
    }
  }

  private func selectedNodeDescription(_ node: MemoryPlanetNode) -> String {
    if node.kind == .record {
      return node.detail.map { "来自\($0)" } ?? "成长记录"
    }
    let relatedCount = graph.edges.filter { $0.toID == node.id }.count
    return "关联\(relatedCount)条记录"
  }
}

private struct PlanetRecordPopup: View {
  let record: GrowthRecord
  let onClose: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.sm) {
      Capsule()
        .fill(ShiguangTheme.Warm.tertiaryInk.opacity(0.42))
        .frame(width: 36, height: 5)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)

      HStack(alignment: .top) {
        VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.xxs) {
          Text(record.title?.isEmpty == false ? record.title! : "成长记录")
            .font(ShiguangTheme.Typography.sectionTitle)
            .foregroundStyle(ShiguangTheme.Warm.ink)
            .lineLimit(2)

          Text(record.createdAt.formatted(date: .abbreviated, time: .shortened))
            .font(ShiguangTheme.Typography.caption)
            .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
        }

        Spacer()

        Button(action: onClose) {
          Image(systemName: "xmark.circle.fill")
            .font(.system(size: 24))
            .symbolRenderingMode(.hierarchical)
            .frame(
              width: ShiguangTheme.Size.minimumTap,
              height: ShiguangTheme.Size.minimumTap
            )
        }
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .accessibilityLabel("关闭记录弹窗")
        .accessibilityIdentifier("planet.recordPopup.close")
      }

      if let source = record.source, !source.isEmpty {
        Label("来自\(source)", systemImage: "person.crop.circle")
          .font(ShiguangTheme.Typography.callout)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      }

      if !record.mediaURLs.isEmpty {
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: ShiguangTheme.Spacing.xs) {
            ForEach(Array(record.mediaURLs.enumerated()), id: \.offset) { index, url in
              popupMedia(url: url)
                .frame(width: 126, height: 88)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                  RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(.white.opacity(0.5), lineWidth: 0.7)
                }
                .accessibilityLabel("记录照片\(index + 1)")
                .accessibilityIdentifier("planet.recordPopup.photo.\(index)")
            }
          }
        }
      }

      Text(record.text.isEmpty ? "这条记录暂时没有文字内容。" : record.text)
        .font(ShiguangTheme.Typography.body)
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .lineLimit(3)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(.horizontal, ShiguangTheme.Spacing.md)
    .padding(.top, ShiguangTheme.Spacing.xs)
    .padding(.bottom, ShiguangTheme.Spacing.md)
    .planetLiquidGlass(cornerRadius: 30)
    .shadow(color: .black.opacity(0.22), radius: 28, y: 12)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("planet.recordPopup")
  }

  @ViewBuilder
  private func popupMedia(url: URL) -> some View {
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
        ZStack {
          ShiguangTheme.Warm.canvasRaised
          Image(systemName: "photo")
            .font(.system(size: 22, weight: .medium))
            .foregroundStyle(ShiguangTheme.Warm.tertiaryInk)
        }
      }
    }
  }
}

private extension View {
  @ViewBuilder
  func planetLiquidGlass(cornerRadius: CGFloat) -> some View {
    let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    if #available(iOS 26.0, *) {
      background(.white.opacity(0.36), in: shape)
        .glassEffect(.regular.tint(.white.opacity(0.14)), in: shape)
        .overlay { shape.stroke(.white.opacity(0.62), lineWidth: 0.8) }
    } else {
      background(.ultraThinMaterial, in: shape)
        .background(.white.opacity(0.6), in: shape)
        .overlay { shape.stroke(.white.opacity(0.72), lineWidth: 0.8) }
    }
  }
}

private extension MemoryPlanetScope {
  var title: String {
    switch self {
    case .all: "全部"
    case .topic: "主题"
    case .family: "家人"
    case .mood: "心情"
    }
  }
}
