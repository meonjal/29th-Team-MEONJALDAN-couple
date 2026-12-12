import Testing

@testable import HomeFeature

private struct StubHealthChecker: HealthChecking {
  let result: Result<String, Error>
  func status() async throws -> String { try result.get() }
}

private struct StubError: Error {}

@MainActor
struct HomeViewModelTests {
  @Test func 서버_상태를_불러오면_loaded가_된다() async {
    let viewModel = HomeViewModel(healthChecker: StubHealthChecker(result: .success("ok")))

    await viewModel.load()

    #expect(viewModel.state == .loaded("ok"))
  }

  @Test func 요청이_실패하면_failed가_된다() async {
    let viewModel = HomeViewModel(healthChecker: StubHealthChecker(result: .failure(StubError())))

    await viewModel.load()

    #expect(viewModel.state == .failed)
  }
}
