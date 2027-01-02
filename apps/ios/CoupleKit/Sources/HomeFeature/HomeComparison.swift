import Foundation

/// Each presentation receives its full ten seconds of foreground time.
struct HomeComparison: Equatable {
  let first: HomeVariant
  private(set) var showingSecond = false
  private(set) var remaining: TimeInterval = 10
  private var startedAt: TimeInterval?

  init(first: HomeVariant) {
    self.first = first
  }

  var current: HomeVariant { showingSecond ? first.other : first }

  mutating func resume(at time: TimeInterval) {
    if startedAt == nil { startedAt = time }
  }

  mutating func pause(at time: TimeInterval) {
    guard let startedAt else { return }
    remaining = max(0, remaining - max(0, time - startedAt))
    self.startedAt = nil
  }

  /// Returns true after both variants have been shown.
  mutating func advance(at time: TimeInterval) -> Bool {
    pause(at: time)
    guard remaining <= 0 else { return false }
    if showingSecond { return true }
    showingSecond = true
    remaining = 10
    return false
  }
}

extension HomeVariant {
  var other: HomeVariant { self == .variantA ? .variantB : .variantA }
}
