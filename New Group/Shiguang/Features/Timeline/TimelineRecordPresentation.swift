import Foundation

enum TimelineRecordPresentation {
  static func primaryText(for record: GrowthRecord) -> String {
    if let title = record.title?.trimmingCharacters(in: .whitespacesAndNewlines),
       !title.isEmpty {
      return title
    }
    let text = record.text.trimmingCharacters(in: .whitespacesAndNewlines)
    if !text.isEmpty {
      return text
    }
    switch record.kind {
    case .photo: return "照片记录"
    case .video: return "视频记录"
    case .audio: return "录音记录"
    case .imported: return "导入记录"
    case .journal, .text: return "成长记录"
    }
  }

  static func sourceLine(for record: GrowthRecord) -> String {
    let source = record.source ?? "家人"
    switch record.kind {
    case .audio: return "\(source)上传了一段录音"
    case .photo: return "\(source)上传了\(record.mediaURLs.count)张照片"
    case .video: return "\(source)上传了一段视频"
    case .imported:
      return source == "其他平台" ? "从其他平台导入了一条记录" : "\(source)导入了一条记录"
    case .journal, .text: return "\(source)写了一篇日记"
    }
  }

  static func matchesSearch(_ record: GrowthRecord, query: String) -> Bool {
    let value = query.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !value.isEmpty else { return true }
    return [
      primaryText(for: record),
      sourceLine(for: record),
      record.title ?? "",
      record.text,
      record.source ?? "",
    ].contains { $0.localizedCaseInsensitiveContains(value) }
  }

  static func isFirstMoment(_ record: GrowthRecord) -> Bool {
    let hasFirstTag = record.tags.contains { tag in
      tag.trimmingCharacters(in: .whitespacesAndNewlines) == "第一次"
    }
    return hasFirstTag || record.text.contains("第一次")
  }

  static func distinctTagCount(in records: [GrowthRecord]) -> Int {
    Set(
      records
        .flatMap(\.userVisibleTags)
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
    ).count
  }
}
