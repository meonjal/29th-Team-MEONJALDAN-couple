import DesignSystem
import Observation

public enum HomeHighlightType: String, Equatable, Sendable {
  case diary = "DIARY"
  case heart = "HEART"
}

public enum HomeRecordMenuCloseMethod: String, Equatable, Sendable {
  case dim
  case drag
  case back
}

public enum HomeRecordAction: String, Equatable, Sendable, CaseIterable {
  case photo
  case doodle
  case text
  case voice

  public var title: String {
    switch self {
    case .photo: "사진"
    case .doodle: "낙서"
    case .text: "텍스트"
    case .voice: "음성"
    }
  }

  public var accessibilityTitle: String { "\(title) 남기기" }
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

/// 업무 도메인별 API(`users`, `couples`, `notifications`, `activities`)가 준비되기 전까지
/// 홈 화면 개발·검증에 사용하는 로컬 기본 어댑터.
/// 도메인 API가 추가되면 `HomeFetching`을 구현하는 도메인 조합 어댑터로 교체한다.
public struct PreviewHomeFetcher: HomeFetching {
  public init() {}

  public func fetchHome() async throws -> HomeSummary {
    HomeSummary(
      myName: "지민",
      partnerName: "서준",
      daysTogether: 128,
      unreadNotificationCount: 2,
      myCharacterAssetKey: "character_me",
      partnerCharacterAssetKey: "character_partner",
      latestHighlight: HomeHighlight(
        type: .diary,
        message: "서준님이 오늘의 일기를 남겼어요",
        ctaLabel: "읽기",
        targetId: "diary-2026-12-20"
      )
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
  public private(set) var questionCard: TodayQuestionCardState = .hidden
  private let fetcher: HomeFetching
  private let questionFetcher: TodayQuestionFetching
  private let analytics: AnalyticsTracking
  private var hasTrackedHomeViewed = false
  private var loadGeneration: UInt64 = 0
  private var questionGeneration: UInt64 = 0

  public init(
    fetcher: HomeFetching = PreviewHomeFetcher(),
    questionFetcher: TodayQuestionFetching = PreviewTodayQuestionFetcher(),
    analytics: AnalyticsTracking = NoopAnalyticsTracker()
  ) {
    self.fetcher = fetcher
    self.questionFetcher = questionFetcher
    self.analytics = analytics
  }

  /// 카드의 상대 이름. 홈 요약을 아직 못 받았으면 "상대"로 쓴다.
  public var partnerName: String {
    if case .loaded(let summary) = state { return summary.partnerName }
    return "상대"
  }

  public func load() async {
    loadGeneration &+= 1
    let currentGeneration = loadGeneration
    state = .loading
    do {
      let summary = try await fetcher.fetchHome()
      guard currentGeneration == loadGeneration, !Task.isCancelled else { return }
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
    } catch is CancellationError {
      return
    } catch {
      guard currentGeneration == loadGeneration, !Task.isCancelled else { return }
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

  /// 시트를 연다. 열렸으면 true를 돌려주고, 호출한 쪽이 `loadTodayQuestion()`을 부른다.
  @discardableResult
  public func tapFab() -> Bool {
    guard !isRecordMenuExpanded else { return false }
    isRecordMenuExpanded = true
    questionCard = .loading
    analytics.track(
      event: "home_fab_clicked",
      properties: ["selected_tab": selectedTab.rawValue]
    )
    return true
  }

  /// 시트를 열 때마다 오늘의 질문을 다시 부른다. 실패하면 카드를 숨긴다.
  public func loadTodayQuestion() async {
    questionGeneration &+= 1
    let generation = questionGeneration
    questionCard = .loading
    let next: TodayQuestionCardState
    do {
      next = .loaded(try await questionFetcher.fetchTodayQuestion())
    } catch is CancellationError {
      return
    } catch {
      next = .hidden
    }
    guard generation == questionGeneration, !Task.isCancelled else { return }
    questionCard = next
  }

  public func closeRecordMenu(method: HomeRecordMenuCloseMethod) {
    guard isRecordMenuExpanded else { return }
    isRecordMenuExpanded = false
    analytics.track(
      event: "home_record_menu_closed",
      properties: ["close_method": method.rawValue]
    )
  }

  @discardableResult
  public func selectRecordAction(_ action: HomeRecordAction) -> Bool {
    guard isRecordMenuExpanded else { return false }
    isRecordMenuExpanded = false
    analytics.track(
      event: "home_record_action_selected",
      properties: ["action": action.rawValue]
    )
    return true
  }

  /// 카드 버튼. 시트를 닫고 할 일(답하기·콕 찌르기·보러가기)을 돌려준다. 카드가 없으면 nil.
  @discardableResult
  public func selectQuestionAction() -> TodayQuestionAction? {
    guard isRecordMenuExpanded, case .loaded(let question) = questionCard else { return nil }
    isRecordMenuExpanded = false
    analytics.track(
      event: "today_question_card_clicked",
      properties: [
        "action": question.action.rawValue,
        "question_number": String(question.number),
      ]
    )
    return question.action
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
