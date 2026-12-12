import APIClient
import Observation

/// 서버 상태 확인. 테스트에서 가짜 구현으로 바꿀 수 있게 프로토콜로 둔다.
public protocol HealthChecking: Sendable {
  func status() async throws -> String
}

public struct LiveHealthChecker: HealthChecking {
  public init() {}

  public func status() async throws -> String {
    try await HealthAPI.getHealth().status
  }
}

@MainActor
@Observable
public final class HomeViewModel {
  public enum State: Equatable {
    case idle
    case loading
    case loaded(String)
    case failed
  }

  public private(set) var state: State = .idle
  private let healthChecker: HealthChecking

  public init(healthChecker: HealthChecking = LiveHealthChecker()) {
    self.healthChecker = healthChecker
  }

  public func load() async {
    state = .loading
    do {
      state = .loaded(try await healthChecker.status())
    } catch {
      state = .failed
    }
  }
}
