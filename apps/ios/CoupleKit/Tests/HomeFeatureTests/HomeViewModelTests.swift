import APIClient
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

private struct TrackedEvent: Equatable, Sendable {
  let name: String
  let properties: [String: String]
}

private final class SpyAnalyticsTracker: AnalyticsTracking, @unchecked Sendable {
  private(set) var events: [TrackedEvent] = []

  func track(event: String, properties: [String: String]) {
    events.append(TrackedEvent(name: event, properties: properties))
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

  @Test func 최초_loaded_시_home_viewed가_한_번만_발화된다() async {
    let spy = SpyAnalyticsTracker()
    let summary = makeSampleSummary()
    let viewModel = HomeViewModel(
      fetcher: StubHomeFetcher([.failure(StubError()), .success(summary), .success(summary)]),
      analytics: spy
    )

    await viewModel.load()
    #expect(spy.events.isEmpty)

    await viewModel.load()
    await viewModel.load()

    #expect(
      spy.events == [
        TrackedEvent(
          name: "home_viewed",
          properties: [
            "days_together": "128",
            "has_highlight": "true",
            "unread_notification_count": "2",
          ]
        )
      ]
    )
  }

  @Test func 말풍선_클릭_시_highlight_bubble_clicked가_중복_없이_발화된다() async {
    let spy = SpyAnalyticsTracker()
    let summary = makeSampleSummary()
    let viewModel = HomeViewModel(
      fetcher: StubHomeFetcher([.success(summary)]),
      analytics: spy
    )
    await viewModel.load()

    _ = viewModel.consumeHighlight()
    _ = viewModel.consumeHighlight()

    let bubbleEvents = spy.events.filter { $0.name == "highlight_bubble_clicked" }
    #expect(
      bubbleEvents == [
        TrackedEvent(
          name: "highlight_bubble_clicked",
          properties: [
            "highlight_type": "diary",
            "target_id": "diary-2026-12-20",
          ]
        )
      ]
    )
  }

  @Test func 다른_탭으로_변경될_때만_home_tab_selected가_발화된다() {
    let spy = SpyAnalyticsTracker()
    let viewModel = HomeViewModel(
      fetcher: StubHomeFetcher([.success(makeSampleSummary())]),
      analytics: spy
    )

    viewModel.selectTab(.home)
    viewModel.selectTab(.record)
    viewModel.selectTab(.record)
    viewModel.selectTab(.home)

    #expect(
      spy.events == [
        TrackedEvent(name: "home_tab_selected", properties: ["tab": "record"]),
        TrackedEvent(name: "home_tab_selected", properties: ["tab": "home"]),
      ]
    )
  }

  @Test func FAB_클릭_시_현재_선택된_탭과_함께_home_fab_clicked가_중복_없이_발화된다() {
    let spy = SpyAnalyticsTracker()
    let viewModel = HomeViewModel(
      fetcher: StubHomeFetcher([.success(makeSampleSummary())]),
      analytics: spy
    )

    #expect(viewModel.tapFab() == true)
    #expect(viewModel.tapFab() == false)
    viewModel.closeRecordMenu(method: .chevron)
    viewModel.selectTab(.record)
    #expect(viewModel.tapFab() == true)

    let fabEvents = spy.events.filter { $0.name == "home_fab_clicked" }
    #expect(
      fabEvents == [
        TrackedEvent(name: "home_fab_clicked", properties: ["selected_tab": "home"]),
        TrackedEvent(name: "home_fab_clicked", properties: ["selected_tab": "record"]),
      ]
    )

    let chevronCloseEvents = spy.events.filter { $0.name == "home_record_menu_closed" }
    #expect(
      chevronCloseEvents == [
        TrackedEvent(name: "home_record_menu_closed", properties: ["close_method": "chevron"])
      ]
    )
  }

  @Test func FAB_스피드다이얼_열기_닫기_및_액션_선택_시_상태와_이벤트가_갱신된다() {
    let spy = SpyAnalyticsTracker()
    let viewModel = HomeViewModel(
      fetcher: StubHomeFetcher([.success(makeSampleSummary())]),
      analytics: spy
    )

    #expect(viewModel.isRecordMenuExpanded == false)

    viewModel.tapFab()
    #expect(viewModel.isRecordMenuExpanded == true)

    viewModel.closeRecordMenu(method: .dim)
    viewModel.closeRecordMenu(method: .chevron)
    #expect(viewModel.isRecordMenuExpanded == false)

    #expect(viewModel.selectRecordAction(.write) == false)

    viewModel.tapFab()
    #expect(viewModel.selectRecordAction(.doodle) == true)
    #expect(viewModel.isRecordMenuExpanded == false)

    let closedEvents = spy.events.filter { $0.name == "home_record_menu_closed" }
    #expect(
      closedEvents == [
        TrackedEvent(name: "home_record_menu_closed", properties: ["close_method": "dim"])
      ]
    )

    let actionEvents = spy.events.filter { $0.name == "home_record_action_selected" }
    #expect(
      actionEvents == [
        TrackedEvent(name: "home_record_action_selected", properties: ["action": "doodle"])
      ]
    )
  }

  @Test func 취소_오류_발생_시_failed로_전이되지_않는다() async {
    let viewModel = HomeViewModel(fetcher: StubHomeFetcher([.failure(CancellationError())]))

    await viewModel.load()

    #expect(viewModel.state == .loading)
  }

  @Test func LiveHomeFetcher_매핑이_DIARY_HEART_nil을_정확히_변환한다() {
    let diaryResponse = GetHomeResponse(
      myName: "지민",
      partnerName: "서준",
      daysTogether: 128,
      unreadNotificationCount: 1,
      myCharacterAssetKey: "character_me",
      partnerCharacterAssetKey: "character_partner",
      latestHighlight: HomeHighlightResponse(
        type: .diary,
        message: "일기",
        ctaLabel: "읽기",
        targetId: "d-1"
      )
    )
    let heartResponse = GetHomeResponse(
      myName: "지민",
      partnerName: "서준",
      daysTogether: 128,
      unreadNotificationCount: 0,
      myCharacterAssetKey: "character_me",
      partnerCharacterAssetKey: "character_partner",
      latestHighlight: HomeHighlightResponse(
        type: .heart,
        message: "마음",
        ctaLabel: "나도 보내기",
        targetId: "h-1"
      )
    )
    let emptyResponse = GetHomeResponse(
      myName: "지민",
      partnerName: "서준",
      daysTogether: 128,
      unreadNotificationCount: 0,
      myCharacterAssetKey: "character_me",
      partnerCharacterAssetKey: "character_partner",
      latestHighlight: nil
    )

    #expect(LiveHomeFetcher.map(diaryResponse).latestHighlight?.type == .diary)
    #expect(LiveHomeFetcher.map(heartResponse).latestHighlight?.type == .heart)
    #expect(LiveHomeFetcher.map(emptyResponse).latestHighlight == nil)
  }
}
