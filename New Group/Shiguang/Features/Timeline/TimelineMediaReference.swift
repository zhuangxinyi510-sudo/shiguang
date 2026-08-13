import Foundation

enum TimelineMediaReference: Equatable, Sendable {
  case fixtureAsset(String)
  case localFile(URL)

  init(url: URL) {
    let fixtureSchemes = ["fixture", "shiguang-fixture"]
    if let scheme = url.scheme,
       fixtureSchemes.contains(scheme),
       let assetName = url.host,
       !assetName.isEmpty {
      self = .fixtureAsset(assetName)
    } else {
      self = .localFile(url)
    }
  }
}
