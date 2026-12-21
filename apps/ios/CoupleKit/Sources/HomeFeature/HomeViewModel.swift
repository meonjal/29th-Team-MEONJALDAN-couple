import APIClient
import DesignSystem
import Observation

public enum HomeHighlightType: String, Equatable, Sendable {
  case diary = "DIARY"
  case heart = "HEART"
}

public enum HomeRecordMenuCloseMethod: String, Equatable, Sendable {
  case dim
  case chevron
}

public enum HomeRecordAction: String, Equatable, Sendable, CaseIterable {
  case question
  case write
  case doodle
  case camera

  public var accessibilityTitle: String {
    switch self {
    case .question: "오늘의 질문 기록"
    case .write: "글쓰기"
    case .doodle: "낙서하기"
    case .camera: "사진 찍기"
    }
  }
}

public struct HomeHighlight: Equatable, Sendable {
  public let type: HomeHighlightType
  public let message: String
  public let ctaLabel: String
  public let targetId: String

  public init(
    type: HomeHighlightType,
    message: String,
    ctaLabel: String,
    targetId: String
  ) {
    self.type = type
    self.message = message
    self.ctaLabel = ctaLabel
    self.targetId = targetId
  }
}

public struct HomeSummary: Equatable, Sendable {
  public let myName: String
  public let partnerName: String
  public let daysTogether: Int
  public let unreadNotificationCount: Int
  public let myCharacterAssetKey: String
  public let partnerCharacterAssetKey: String
  public let latestHighlight: HomeHighlight?

  public init(
    myName: String,
    partnerName: String,
    daysTogether: Int,
    unreadNotificationCount: Int,
    myCharacterAssetKey: String,
    partnerCharacterAssetKey: String,
    latestHighlight: HomeHighlight?
  ) {
    self.myName = myName
    self.partnerName = partnerName
    self.daysTogether = daysTogether
    self.unreadNotificationCount = unreadNotificationCount
    self.myCharacterAssetKey = myCharacterAssetKey
    self.partnerCharacterAssetKey = partnerCharacterAssetKey
    self.latestHighlight = latestHighlight
  }

  public func clearingHighlight() -> HomeSummary {
    HomeSummary(
      myName: myName,
      partnerName: partnerName,
      daysTogether: daysTogether,
      unreadNotificationCount: unreadNotificationCount,
      myCharacterAssetKey: myCharacterAssetKey,
      partnerCharacterAssetKey: partnerCharacterAssetKey,
      latestHighlight: nil
    )
  }
}

/// 홈 요약 조회. 테스트에서 가짜 구현으로 바꿀 수 있게 프로토콜로 둔다.
public protocol HomeFetching: Sendable {
  func fetchHome() async throws -> HomeSummary
}

public struct LiveHomeFetcher: HomeFetching {
  public init() {}

  public func fetchHome() async throws -> HomeSummary {
    let response = try await HomeAPI.getHome().data
    let highlight: HomeHighlight? = response.latestHighlight.map { item in
      let type: HomeHighlightType =
        switch item.type {
        case .diary: .diary
        case .heart: .heart
        }
      return HomeHighlight(
        type: type,
        message: item.message,
        ctaLabel: item.ctaLabel,
        targetId: item.targetId
      )
    }
    return HomeSummary(
      myName: response.myName,
      partnerName: response.partnerName,
      daysTogether: response.daysTogether,
      unreadNotificationCount: response.unreadNotificationCount,
      myCharacterAssetKey: response.myCharacterAssetKey,
      partnerCharacterAssetKey: response.partnerCharacterAssetKey,
      latestHighlight: highlight
    )
  }
}

@MainActor
@Observable
public final class HomeViewModel {
  public enum State: Equatable {
    case loading
    case loaded(HomeSummary)
    case failed
  }

  public private(set) var state: State = .loading
  public private(set) var selectedTab: BottomNavTab = .home
  public private(set) var isRecordMenuExpanded: Bool = false
  private let fetcher: HomeFetching
  private let analytics: AnalyticsTracking
  private var hasTrackedHomeViewed = false

  public init(
    fetcher: HomeFetching = LiveHomeFetcher(),
    analytics: AnalyticsTracking = NoopAnalyticsTracker()
  ) {
    self.fetcher = fetcher
    self.analytics = analytics
  }

  public func load() async {
    state = .loading
    do {
      let summary = try await fetcher.fetchHome()
      state = .loaded(summary)
      if !hasTrackedHomeViewed {
        hasTrackedHomeViewed = true
        analytics.track(
          event: "home_viewed",
          properties: [
            "days_together": String(summary.daysTogether),
            "has_highlight": summary.latestHighlight != nil ? "true" : "false",
            "unread_notification_count": String(summary.unreadNotificationCount),
          ]
        )
      }
    } catch {
      state = .failed
    }
  }

  public func selectTab(_ tab: BottomNavTab) {
    guard tab != selectedTab else { return }
    selectedTab = tab
    analytics.track(
      event: "home_tab_selected",
      properties: ["tab": tab.rawValue]
    )
  }

  public func tapFab() {
    isRecordMenuExpanded = true
    analytics.track(
      event: "home_fab_clicked",
      properties: ["selected_tab": selectedTab.rawValue]
    )
  }

  public func closeRecordMenu(method: HomeRecordMenuCloseMethod = .chevron) {
    guard isRecordMenuExpanded else { return }
    isRecordMenuExpanded = false
    analytics.track(
      event: "home_record_menu_closed",
      properties: ["close_method": method.rawValue]
    )
  }

  public func selectRecordAction(_ action: HomeRecordAction) {
    isRecordMenuExpanded = false
    analytics.track(
      event: "home_record_action_selected",
      properties: ["action": action.rawValue]
    )
  }

  /// 말풍선 바로가기 진입 시 최신 소식을 읽음 처리(로컬 상태에서 제거)하고 이동 대상을 반환한다.
  @discardableResult
  public func consumeHighlight() -> HomeHighlight? {
    guard case .loaded(let summary) = state, let highlight = summary.latestHighlight else {
      return nil
    }
    state = .loaded(summary.clearingHighlight())
    analytics.track(
      event: "highlight_bubble_clicked",
      properties: [
        "highlight_type": highlight.type.rawValue.lowercased(),
        "target_id": highlight.targetId,
      ]
    )
    return highlight
  }
}
