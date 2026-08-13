import Foundation

enum GrowthRecordTag {
  static let firstMomentTaskPrefix = "第一次任务:"

  static func userVisible(_ tags: [String]) -> [String] {
    tags.filter { tag in
      !tag.trimmingCharacters(in: .whitespacesAndNewlines)
        .hasPrefix(firstMomentTaskPrefix)
    }
  }
}

enum GrowthRecordKind: String, Codable, CaseIterable, Sendable {
  case text
  case journal
  case photo
  case video
  case audio
  case imported

  init(from decoder: any Decoder) throws {
    let container = try decoder.singleValueContainer()
    let rawValue = try container.decode(String.self)
    if rawValue == "import" {
      self = .imported
      return
    }
    guard let kind = Self(rawValue: rawValue) else {
      throw DecodingError.dataCorruptedError(
        in: container,
        debugDescription: "Unsupported growth record kind: \(rawValue)"
      )
    }
    self = kind
  }

  func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(rawValue)
  }
}

struct GrowthRecordMetadata: Codable, Equatable, Sendable {
  let title: String?
  let tags: [String]
  let mediaURLs: [URL]
  let thumbnailURL: URL?
  let duration: TimeInterval?
  let source: String?
  let visibility: String?
  let childName: String?

  var mediaURL: URL? {
    mediaURLs.first
  }

  func usingLegacyTagsWhenNeeded(_ legacyTags: [String]) -> Self {
    guard tags.isEmpty, !legacyTags.isEmpty else {
      return self
    }
    return Self(
      title: title,
      tags: legacyTags,
      mediaURLs: mediaURLs,
      thumbnailURL: thumbnailURL,
      duration: duration,
      source: source,
      visibility: visibility,
      childName: childName
    )
  }

  init(
    title: String? = nil,
    tags: [String] = [],
    mediaURLs: [URL] = [],
    mediaURL: URL? = nil,
    thumbnailURL: URL? = nil,
    duration: TimeInterval? = nil,
    source: String? = nil,
    visibility: String? = nil,
    childName: String? = nil
  ) {
    self.title = title
    self.tags = tags
    self.mediaURLs = mediaURLs.isEmpty ? mediaURL.map { [$0] } ?? [] : mediaURLs
    self.thumbnailURL = thumbnailURL
    self.duration = duration
    self.source = source
    self.visibility = visibility
    self.childName = childName
  }

  private enum CodingKeys: String, CodingKey {
    case title
    case tags
    case mediaURLs
    case mediaURL
    case thumbnailURL
    case duration
    case source
    case visibility
    case childName
  }

  init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    title = try container.decodeIfPresent(String.self, forKey: .title)
    tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
    let pluralURLs = try container.decodeIfPresent([URL].self, forKey: .mediaURLs)
    let singularURL = try container.decodeIfPresent(URL.self, forKey: .mediaURL)
    mediaURLs =
      if let pluralURLs, !pluralURLs.isEmpty {
        pluralURLs
      } else {
        singularURL.map { [$0] } ?? []
      }
    thumbnailURL = try container.decodeIfPresent(URL.self, forKey: .thumbnailURL)
    duration = try container.decodeIfPresent(TimeInterval.self, forKey: .duration)
    source = try container.decodeIfPresent(String.self, forKey: .source)
    visibility = try container.decodeIfPresent(String.self, forKey: .visibility)
    childName = try container.decodeIfPresent(String.self, forKey: .childName)
  }

  func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encodeIfPresent(title, forKey: .title)
    try container.encode(tags, forKey: .tags)
    try container.encode(mediaURLs, forKey: .mediaURLs)
    try container.encodeIfPresent(thumbnailURL, forKey: .thumbnailURL)
    try container.encodeIfPresent(duration, forKey: .duration)
    try container.encodeIfPresent(source, forKey: .source)
    try container.encodeIfPresent(visibility, forKey: .visibility)
    try container.encodeIfPresent(childName, forKey: .childName)
  }
}

struct GrowthRecord: Codable, Equatable, Identifiable, Sendable {
  let id: UUID
  let text: String
  let createdAt: Date
  let kind: GrowthRecordKind
  let metadata: GrowthRecordMetadata?

  var title: String? {
    metadata?.title
  }

  var tags: [String] {
    metadata?.tags ?? []
  }

  var userVisibleTags: [String] {
    GrowthRecordTag.userVisible(tags)
  }

  var mediaURL: URL? {
    metadata?.mediaURL
  }

  var mediaURLs: [URL] {
    metadata?.mediaURLs ?? []
  }

  var thumbnailURL: URL? {
    metadata?.thumbnailURL
  }

  var duration: TimeInterval? {
    metadata?.duration
  }

  var audioDuration: TimeInterval? {
    metadata?.duration
  }

  var source: String? {
    metadata?.source
  }

  var visibility: String? {
    metadata?.visibility
  }

  var childName: String? {
    metadata?.childName
  }

  init(
    id: UUID,
    text: String,
    createdAt: Date,
    kind: GrowthRecordKind,
    metadata: GrowthRecordMetadata? = nil
  ) {
    self.id = id
    self.text = text
    self.createdAt = createdAt
    self.kind = kind
    self.metadata = metadata
  }

  init(
    id: UUID,
    text: String,
    createdAt: Date,
    kind: GrowthRecordKind,
    title: String?,
    tags: [String] = [],
    mediaURLs: [URL] = [],
    mediaURL: URL? = nil,
    thumbnailURL: URL? = nil,
    duration: TimeInterval? = nil,
    source: String? = nil,
    visibility: String? = nil,
    childName: String? = nil
  ) {
    self.init(
      id: id,
      text: text,
      createdAt: createdAt,
      kind: kind,
      metadata: GrowthRecordMetadata(
        title: title,
        tags: tags,
        mediaURLs: mediaURLs,
        mediaURL: mediaURL,
        thumbnailURL: thumbnailURL,
        duration: duration,
        source: source,
        visibility: visibility,
        childName: childName
      )
    )
  }

  private enum CodingKeys: String, CodingKey {
    case id
    case text
    case createdAt
    case kind
    case metadata
    case title
    case tags
    case mediaURLs
    case mediaURL
    case thumbnailURL
    case duration
    case source
    case visibility
    case childName
  }

  init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    id = try container.decode(UUID.self, forKey: .id)
    text = try container.decode(String.self, forKey: .text)
    createdAt = try container.decode(Date.self, forKey: .createdAt)
    kind = try container.decodeIfPresent(GrowthRecordKind.self, forKey: .kind) ?? .text
    if let nestedMetadata = try container.decodeIfPresent(
      GrowthRecordMetadata.self,
      forKey: .metadata
    ) {
      let legacyTags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
      metadata = nestedMetadata.usingLegacyTagsWhenNeeded(legacyTags)
    } else {
      let title = try container.decodeIfPresent(String.self, forKey: .title)
      let tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
      let pluralURLs = try container.decodeIfPresent([URL].self, forKey: .mediaURLs)
      let singularURL = try container.decodeIfPresent(URL.self, forKey: .mediaURL)
      let thumbnailURL = try container.decodeIfPresent(URL.self, forKey: .thumbnailURL)
      let duration = try container.decodeIfPresent(TimeInterval.self, forKey: .duration)
      let source = try container.decodeIfPresent(String.self, forKey: .source)
      let visibility = try container.decodeIfPresent(String.self, forKey: .visibility)
      let childName = try container.decodeIfPresent(String.self, forKey: .childName)
      let mediaURLs =
        if let pluralURLs, !pluralURLs.isEmpty {
          pluralURLs
        } else {
          singularURL.map { [$0] } ?? []
        }
      let hasLegacyMetadata =
        title != nil || !tags.isEmpty || !mediaURLs.isEmpty || thumbnailURL != nil || duration != nil || source != nil
          || visibility != nil || childName != nil
      metadata = hasLegacyMetadata
        ? GrowthRecordMetadata(
          title: title,
          tags: tags,
          mediaURLs: mediaURLs,
          thumbnailURL: thumbnailURL,
          duration: duration,
          source: source,
          visibility: visibility,
          childName: childName
        )
        : nil
    }
  }

  func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(id, forKey: .id)
    try container.encode(text, forKey: .text)
    try container.encode(createdAt, forKey: .createdAt)
    try container.encode(kind, forKey: .kind)
    try container.encodeIfPresent(metadata, forKey: .metadata)
  }
}

enum GrowthRecordValidationError: Error, Equatable {
  case emptyText
  case emptyContent
  case emptyMedia
}
