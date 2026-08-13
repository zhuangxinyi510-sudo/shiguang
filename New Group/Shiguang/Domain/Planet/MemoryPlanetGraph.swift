import Foundation

enum MemoryPlanetScope: String, CaseIterable, Sendable {
  case all
  case topic
  case family
  case mood
}

enum MemoryPlanetNodeKind: String, Sendable {
  case record
  case topic
  case family
  case mood
}

struct MemoryPlanetNode: Equatable, Identifiable, Sendable {
  let id: String
  let recordID: UUID?
  let kind: MemoryPlanetNodeKind
  let label: String
  let detail: String?
  let createdAt: Date?
}

struct MemoryPlanetEdge: Equatable, Hashable, Sendable {
  let fromID: String
  let toID: String
}

struct MemoryPlanetGraph: Equatable, Sendable {
  static let maximumRecordNodes = 160

  let scope: MemoryPlanetScope
  let nodes: [MemoryPlanetNode]
  let edges: [MemoryPlanetEdge]

  static let empty = MemoryPlanetGraph(scope: .all, nodes: [], edges: [])

  var recordNodes: [MemoryPlanetNode] {
    nodes.filter { $0.kind == .record }
  }

  var anchorNodes: [MemoryPlanetNode] {
    nodes.filter { $0.kind != .record }
  }

  init<S: Sequence>(records: S, scope: MemoryPlanetScope) where S.Element == GrowthRecord {
    let records = Array(
      Self.uniqueSortedRecords(records).prefix(Self.maximumRecordNodes)
    )
    self.scope = scope

    guard scope != .all else {
      nodes = records.map(Self.recordNode)
      edges = []
      return
    }

    let relationships = records.flatMap { record in
      Self.relationships(for: record, scope: scope).map { label in
        (record: record, label: label)
      }
    }
    let relatedRecords = Dictionary(
      relationships.map { ($0.record.id, $0.record) },
      uniquingKeysWith: { current, _ in current }
    ).values.sorted(by: Self.recordOrder)
    let labels = Array(Set(relationships.map(\.label))).sorted()
    let recordNodes = relatedRecords.map(Self.recordNode)
    let anchorNodes = labels.map { label in
      MemoryPlanetNode(
        id: "\(scope.rawValue).\(label)",
        recordID: nil,
        kind: scope.nodeKind,
        label: label,
        detail: nil,
        createdAt: nil
      )
    }
    nodes = recordNodes + anchorNodes
    edges = Array(
      Set(
        relationships.map { relationship in
          MemoryPlanetEdge(
            fromID: "record.\(relationship.record.id.uuidString.lowercased())",
            toID: "\(scope.rawValue).\(relationship.label)"
          )
        }
      )
    ).sorted {
      ($0.fromID, $0.toID) < ($1.fromID, $1.toID)
    }
  }

  private init(
    scope: MemoryPlanetScope,
    nodes: [MemoryPlanetNode],
    edges: [MemoryPlanetEdge]
  ) {
    self.scope = scope
    self.nodes = nodes
    self.edges = edges
  }

  private static let explicitMoodLabels: Set<String> = [
    "开心", "平静", "好奇", "难过", "兴奋", "安心",
  ]

  private static func relationships(
    for record: GrowthRecord,
    scope: MemoryPlanetScope
  ) -> [String] {
    switch scope {
    case .all:
      []
    case .topic:
      normalizedValues(record.userVisibleTags)
    case .family:
      normalizedValues(record.source.map { [$0] } ?? [])
    case .mood:
      normalizedValues(record.userVisibleTags).compactMap { tag in
        if explicitMoodLabels.contains(tag) {
          return tag
        }
        let prefix = "心情:"
        guard tag.hasPrefix(prefix) else {
          return nil
        }
        let value = String(tag.dropFirst(prefix.count))
          .trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
      }
    }
  }

  private static func normalizedValues(_ values: [String]) -> [String] {
    Array(
      Set(
        values.compactMap { value in
          let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines)
          return normalized.isEmpty ? nil : normalized
        }
      )
    ).sorted()
  }

  private static func uniqueSortedRecords<S: Sequence>(_ records: S) -> [GrowthRecord]
  where S.Element == GrowthRecord {
    var byID: [UUID: GrowthRecord] = [:]
    for record in records {
      if let current = byID[record.id], current.createdAt >= record.createdAt {
        continue
      }
      byID[record.id] = record
    }
    return byID.values.sorted(by: recordOrder)
  }

  private static func recordOrder(_ lhs: GrowthRecord, _ rhs: GrowthRecord) -> Bool {
    if lhs.createdAt != rhs.createdAt {
      return lhs.createdAt > rhs.createdAt
    }
    return lhs.id.uuidString < rhs.id.uuidString
  }

  private static func recordNode(_ record: GrowthRecord) -> MemoryPlanetNode {
    let title = record.title?.trimmingCharacters(in: .whitespacesAndNewlines)
    let text = record.text.trimmingCharacters(in: .whitespacesAndNewlines)
    return MemoryPlanetNode(
      id: "record.\(record.id.uuidString.lowercased())",
      recordID: record.id,
      kind: .record,
      label: title?.isEmpty == false ? title! : (text.isEmpty ? "成长记录" : text),
      detail: record.source,
      createdAt: record.createdAt
    )
  }
}

private extension MemoryPlanetScope {
  var nodeKind: MemoryPlanetNodeKind {
    switch self {
    case .all: .record
    case .topic: .topic
    case .family: .family
    case .mood: .mood
    }
  }
}
