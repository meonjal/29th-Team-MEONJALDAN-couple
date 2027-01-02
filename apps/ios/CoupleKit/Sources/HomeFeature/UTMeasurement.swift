import Foundation
import Observation

/// Anonymous, opt-in UT session. Only the encoded result leaves memory on export.
struct UTResult: Codable {
  struct Tap: Codable {
    let variant: String
    let x: Double
    let y: Double
    let target: String
    let ms: Int
  }
  var schema = "kongdak-ut-1"
  var id = UUID()
  var onboarding = false
  var order: String?
  var taps: [Tap] = []
  var recordTabs = 0
  var recordStarts = 0
  var posted = false
  var answered = false
}

@Observable @MainActor
final class UTMeasurement {
  var result = UTResult()
  private var resumed: TimeInterval?
  private var elapsed: TimeInterval = 0

  func begin(first: HomeVariant, now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
    guard result.order == nil else { return }
    result.order = first == .variantA ? "AB" : "BA"
    resumed = now
  }

  func active(_ active: Bool, now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
    guard result.order != nil else { return }
    if active {
      if resumed == nil { resumed = now }
    } else if let start = resumed {
      elapsed += max(0, now - start)
      resumed = nil
    }
  }

  func tap(
    _ variant: HomeVariant, x: Double, y: Double, target: String,
    now: TimeInterval = ProcessInfo.processInfo.systemUptime
  ) {
    guard let resumed, target != "settings", (0...1).contains(x), (0...1).contains(y) else {
      return
    }
    let ms = Int((elapsed + max(0, now - resumed)) * 1000)
    result.taps.append(
      .init(variant: variant == .variantA ? "A" : "B", x: x, y: y, target: target, ms: ms))
  }
}
