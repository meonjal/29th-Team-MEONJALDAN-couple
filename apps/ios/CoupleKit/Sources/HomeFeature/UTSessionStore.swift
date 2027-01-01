import Foundation

/// Only participant-created records are archived. The built-in examples stay in the app.
struct UTSession: Codable, Equatable {
  var records: [UTJournalRecord] = []
  var answer: String?
  var questionNumber: Int?
  var questionText: String?
  var readHighlightID: String?
  var result: UTCharacterType?
  var finishedSurvey = false
}

/// Session files have their own directory so a reset never touches the photo library or app data.
public struct UTSessionStore: Sendable {
  let file: URL

  public init(
    directory: URL = FileManager.default.urls(
      for: .applicationSupportDirectory, in: .userDomainMask)[0]
  ) {
    file = directory.appending(path: "KongdakUT/session.plist")
  }

  func load() throws -> UTSession {
    guard FileManager.default.fileExists(atPath: file.path) else { return UTSession() }
    return try PropertyListDecoder().decode(UTSession.self, from: Data(contentsOf: file))
  }

  func save(_ session: UTSession) throws {
    var directory = file.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    #if os(iOS)
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      try directory.setResourceValues(values)
    #endif
    let encoder = PropertyListEncoder()
    encoder.outputFormat = .binary
    try encoder.encode(session).write(to: file, options: .atomic)
  }

  func reset() throws {
    if FileManager.default.fileExists(atPath: file.path) {
      try FileManager.default.removeItem(at: file)
    }
  }
}

extension UTSession {
  mutating func addAnswer(_ text: String, record: UTJournalRecord) {
    answer = text
    questionNumber = record.questionNumber
    questionText = record.questionPrompt
    records.insert(record, at: 0)
  }
}
