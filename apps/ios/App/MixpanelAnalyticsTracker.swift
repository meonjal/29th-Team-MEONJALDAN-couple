import HomeFeature
import Mixpanel

/// Mixpanel iOS SDK 기반 분석 트래커.
/// 토큰이 비어 있으면 SDK를 초기화하지 않고 안전하게 No-op으로 동작한다.
final class MixpanelAnalyticsTracker: AnalyticsTracking {
  private let isEnabled: Bool

  init(token: String?) {
    let trimmed = token?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    if trimmed.isEmpty {
      self.isEnabled = false
    } else {
      Mixpanel.initialize(token: trimmed, trackAutomaticEvents: false)
      self.isEnabled = true
    }
  }

  func track(event: String, properties: [String: String]) {
    guard isEnabled else { return }
    Mixpanel.mainInstance().track(event: event, properties: properties)
  }
}
