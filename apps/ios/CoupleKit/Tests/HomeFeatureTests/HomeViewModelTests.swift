import DesignSystem
import Testing

@testable import HomeFeature

private final class StubHomeFetcher: HomeFetching, @unchecked Sendable {
  private var results: [Result<HomeSummary, Error>]

  init(_ results: [Result<HomeSummary, Error>]) {
    self.results = results
  }

  func fetchHome() async throws -> HomeSummary {
    let next = results.count > 1 ? results.removeFirst() : results[0]
    return try next.get()
  }
}

private struct StubError: Error {}

private func makeSampleSummary(
  unreadNotificationCount: Int = 2,
  latestHighlight: HomeHighlight? = HomeHighlight(
    type: .diary,
    message: "서준님이 오늘의 일기를 남겼어요",
    ctaLabel: "읽기",
    targetId: "diary-2026-12-20"
  )
) -> HomeSummary {
  HomeSummary(
    myName: "지민",
    partnerName: "서준",
    daysTogether: 128,
    unreadNotificationCount: unreadNotificationCount,
    myCharacterAssetKey: "character_me",
    partnerCharacterAssetKey: "character_partner",
    latestHighlight: latestHighlight
  )
}

@MainActor
struct HomeViewModelTests {
  @Test func 초기_상태는_loading이다() {
    let viewModel = HomeViewModel(fetcher: StubHomeFetcher([.success(makeSampleSummary())]))

    #expect(viewModel.state == .loading)
    #expect(viewModel.selectedTab == .home)
  }

  @Test func 홈_요약을_불러오면_loaded가_된다() async {
    let summary = makeSampleSummary()
    let viewModel = HomeViewModel(fetcher: StubHomeFetcher([.success(summary)]))

    await viewModel.load()

    #expect(viewModel.state == .loaded(summary))
  }

  @Test func 말풍선이_없으면_latestHighlight가_nil인_loaded가_된다() async {
    let summary = makeSampleSummary(unreadNotificationCount: 0, latestHighlight: nil)
    let viewModel = HomeViewModel(fetcher: StubHomeFetcher([.success(summary)]))

    await viewModel.load()

    #expect(viewModel.state == .loaded(summary))
    if case .loaded(let loaded) = viewModel.state {
      #expect(loaded.latestHighlight == nil)
      #expect(loaded.unreadNotificationCount == 0)
    }
  }

  @Test func 말풍선_진입_시_읽음_처리되어_숨겨지고_대상을_반환한다() async {
    let summary = makeSampleSummary()
    let viewModel = HomeViewModel(fetcher: StubHomeFetcher([.success(summary)]))
    await viewModel.load()

    let consumed = viewModel.consumeHighlight()

    #expect(consumed == summary.latestHighlight)
    #expect(viewModel.state == .loaded(summary.clearingHighlight()))
    #expect(viewModel.consumeHighlight() == nil)
  }

  @Test func 요청이_실패하면_failed가_되고_재시도_성공_시_loaded로_복구된다() async {
    let summary = makeSampleSummary()
    let viewModel = HomeViewModel(
      fetcher: StubHomeFetcher([
        .failure(StubError()),
        .success(summary),
      ])
    )

    await viewModel.load()
    #expect(viewModel.state == .failed)

    await viewModel.load()
    #expect(viewModel.state == .loaded(summary))
  }

  @Test func 하단_탭을_선택하면_selectedTab이_갱신된다() {
    let viewModel = HomeViewModel(fetcher: StubHomeFetcher([.success(makeSampleSummary())]))

    viewModel.selectTab(.record)

    #expect(viewModel.selectedTab == .record)
  }
}
