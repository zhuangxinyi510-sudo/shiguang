import Foundation

struct RecordMediaStorage: @unchecked Sendable {
  private let baseURL: URL
  private let fileManager: FileManager

  init(
    baseURL: URL? = nil,
    fileManager: FileManager = .default
  ) {
    let applicationSupport = fileManager.urls(
      for: .applicationSupportDirectory,
      in: .userDomainMask
    ).first ?? fileManager.temporaryDirectory
    self.baseURL = baseURL
      ?? applicationSupport
        .appendingPathComponent("Shiguang", isDirectory: true)
        .appendingPathComponent("Media", isDirectory: true)
    self.fileManager = fileManager
  }

  func store(data: Data, fileExtension: String) throws -> URL {
    let url = try destinationURL(fileExtension: fileExtension)
    try data.write(to: url, options: [.atomic, .completeFileProtection])
    return url
  }

  func copy(
    url sourceURL: URL,
    removeSourceAfterSuccess: Bool = false
  ) throws -> URL {
    let destinationURL = try destinationURL(fileExtension: sourceURL.pathExtension)
    let isScoped = sourceURL.startAccessingSecurityScopedResource()
    defer {
      if isScoped { sourceURL.stopAccessingSecurityScopedResource() }
    }
    do {
      try fileManager.copyItem(at: sourceURL, to: destinationURL)
      try fileManager.setAttributes(
        [.protectionKey: FileProtectionType.complete],
        ofItemAtPath: destinationURL.path
      )
      if removeSourceAfterSuccess {
        try fileManager.removeItem(at: sourceURL)
      }
    } catch {
      try? fileManager.removeItem(at: destinationURL)
      throw error
    }
    return destinationURL
  }

  @discardableResult
  func remove(urls: [URL]) -> [URL] {
    urls.reduce(into: [URL]()) { failures, url in
      guard fileManager.fileExists(atPath: url.path) else { return }
      do {
        try fileManager.removeItem(at: url)
      } catch {
        failures.append(url)
      }
    }
  }

  func owns(url: URL) -> Bool {
    guard url.isFileURL else { return false }
    let root = baseURL.standardizedFileURL.resolvingSymlinksInPath()
    let candidate = url.standardizedFileURL.resolvingSymlinksInPath()
    let rootComponents = root.pathComponents
    let candidateComponents = candidate.pathComponents
    return candidateComponents.count > rootComponents.count
      && candidateComponents.starts(with: rootComponents)
  }

  private func destinationURL(fileExtension: String) throws -> URL {
    try fileManager.createDirectory(
      at: baseURL,
      withIntermediateDirectories: true
    )
    let normalizedExtension = fileExtension
      .lowercased()
      .filter { $0.isLetter || $0.isNumber }
    return baseURL
      .appendingPathComponent(UUID().uuidString)
      .appendingPathExtension(normalizedExtension.isEmpty ? "asset" : normalizedExtension)
  }
}
