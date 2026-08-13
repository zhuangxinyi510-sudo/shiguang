import Foundation

enum GrowthRecordExporter {
  static func jsonData(records: [GrowthRecord]) throws -> Data {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .millisecondsSince1970
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    return try encoder.encode(records)
  }

  static func jsonString(records: [GrowthRecord]) throws -> String {
    let data = try jsonData(records: records)
    guard let value = String(data: data, encoding: .utf8) else {
      throw GrowthRecordExportError.invalidUTF8
    }
    return value
  }

  static func decodeJSON(_ data: Data) throws -> [GrowthRecord] {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .millisecondsSince1970
    return try decoder.decode([GrowthRecord].self, from: data)
  }
}

enum GrowthRecordExportError: Error {
  case invalidUTF8
}
