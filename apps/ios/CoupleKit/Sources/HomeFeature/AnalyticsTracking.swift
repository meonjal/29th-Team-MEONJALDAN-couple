/// 홈 피처의 제품 분석 이벤트 추상화.
/// 실제 SDK(Mixpanel 등)는 App 타깃에서 구현해 주입한다.
public protocol AnalyticsTracking: Sendable {
  func track(event: String, properties: [String: String])
}

extension AnalyticsTracking {
  public func track(event: String) {
    track(event: event, properties: [:])
  }
}

/// 토큰이 없거나 테스트 환경에서 안전하게 아무 동작도 하지 않는 기본 구현.
public struct NoopAnalyticsTracker: AnalyticsTracking {
  public init() {}

  public func track(event: String, properties: [String: String]) {}
}
