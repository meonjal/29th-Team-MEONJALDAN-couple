import DesignSystem
import Foundation
import Observation

public enum HomeHighlightType: String, Equatable, Sendable {
  case diary = "DIARY"
  case heart = "HEART"
}

public enum HomeSheetCloseMethod: String, Equatable, Sendable {
  case dim
  case drag
  case back
}

public typealias HomeRecordMenuCloseMethod = HomeSheetCloseMethod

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
      myName: "짱구",
      partnerName: "수지",
      daysTogether: 128,
      unreadNotificationCount: 2,
      myCharacterAssetKey: "character_me",
      partnerCharacterAssetKey: "character_partner",
      latestHighlight: HomeHighlight(
        type: .diary,
        message: "수지가 오늘의 일기를 남겼어요",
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
  public private(set) var latestReceivedEmotion: EmotionItem?
  public private(set) var latestSentEmotion: EmotionItem?
  public private(set) var emotionCallState: EmotionCallState = .closed
  public private(set) var isEmotionReplySheetPresented: Bool = false
  public private(set) var isSendingEmotion: Bool = false
  public private(set) var repliedEmotionBubbleText: String?
  public private(set) var toast: HomeToast?
  public private(set) var isOnboardingPresented: Bool
  public private(set) var onboardingSessionId: Int = 0
  public private(set) var homeVariant: HomeVariant = .variantA
  public private(set) var variantBRecordFilter: UTRecordCountFilter = .all
  public private(set) var journalRecords: [UTJournalRecord] = UTSampleData.initialRecords
  public private(set) var selectedDiaryDay: Int = 4
  public private(set) var selectedRecordForDetail: UTJournalRecord?
  public private(set) var todayQuestionSheetMode: UTQuestionSheetMode?
  public private(set) var myTodayQuestionAnswer: String?
  public private(set) var myTodayQuestionHasPhoto: Bool = true
  public private(set) var selectedQuestionReactions: Set<UTQuestionReaction> = []
  public private(set) var todayQuestionComments: [String] = []
  public private(set) var isPhotoComposePresented: Bool = false
  public private(set) var isUTSettingsPresented: Bool = false
  private let fetcher: HomeFetching
  private let questionFetcher: TodayQuestionFetching
  private let emotionFetcher: EmotionFetching
  private let analytics: AnalyticsTracking
  private var hasTrackedHomeViewed = false
  private var didSendInCurrentCall = false
  private var callSessionGeneration: UInt64 = 0
  private var loadGeneration: UInt64 = 0
  private var questionGeneration: UInt64 = 0

  public init(
    fetcher: HomeFetching = PreviewHomeFetcher(),
    questionFetcher: TodayQuestionFetching = PreviewTodayQuestionFetcher(),
    emotionFetcher: EmotionFetching = PreviewEmotionFetcher(),
    analytics: AnalyticsTracking = NoopAnalyticsTracker(),
    showOnboardingOnStart: Bool = true
  ) {
    self.fetcher = fetcher
    self.questionFetcher = questionFetcher
    self.emotionFetcher = emotionFetcher
    self.analytics = analytics
    self.isOnboardingPresented = showOnboardingOnStart
  }

  public var hasAnsweredTodayQuestion: Bool {
    myTodayQuestionAnswer != nil
  }

  public var partnerTodayQuestionAnswer: String {
    UTSampleData.partnerQuestionAnswer
  }

  public var currentTodayQuestion: TodayQuestion {
    if myTodayQuestionAnswer != nil {
      return TodayQuestion(
        number: UTSampleData.todayQuestionNumber,
        content: UTSampleData.todayQuestionContent,
        myAnswered: true,
        partnerAnswered: true
      )
    }
    if case .loaded(let question) = questionCard {
      return question
    }
    return TodayQuestion(
      number: UTSampleData.todayQuestionNumber,
      content: UTSampleData.todayQuestionContent,
      myAnswered: false,
      partnerAnswered: true
    )
  }

  public var filteredVariantBRecords: [UTJournalRecord] {
    variantBRecordFilter.apply(to: journalRecords)
  }

  private var myName: String {
    if case .loaded(let summary) = state { return summary.myName }
    return UTSampleData.myName
  }

  public var unreadReceivedEmotion: EmotionItem? {
    guard let received = latestReceivedEmotion, received.isUnread else { return nil }
    return received
  }

  /// 홈 중앙 말풍선 표시 우선순위: 미확인 수신 감정 > 방금 답장 완료 문구 > 기존 일기 하이라이트.
  public var activeBubble: HomeBubbleContent? {
    if let unread = unreadReceivedEmotion {
      return .receivedEmotion(
        unread,
        message: "\(partnerName)가 '\(unread.type.label)'를 보냈어!",
        ctaLabel: "나도 보내기"
      )
    }
    if let repliedText = repliedEmotionBubbleText {
      return .repliedEmotion(message: repliedText)
    }
    if case .loaded(let summary) = state, let highlight = summary.latestHighlight {
      return .highlight(highlight)
    }
    return nil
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
      if let latest = try? await emotionFetcher.fetchLatestEmotions() {
        guard currentGeneration == loadGeneration, !Task.isCancelled else { return }
        latestReceivedEmotion = latest.latestReceived
        latestSentEmotion = latest.latestSent
      }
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
    if myTodayQuestionAnswer != nil {
      questionCard = .loaded(
        TodayQuestion(
          number: UTSampleData.todayQuestionNumber,
          content: UTSampleData.todayQuestionContent,
          myAnswered: true,
          partnerAnswered: true
        )
      )
      return
    }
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

  /// 좌상단 상대 캐릭터 카드 탭: 미확인 수신 감정이 있으면 receivedCall, 없으면 send로 연다.
  public func openEmotionCall() async {
    guard !emotionCallState.isPresented else { return }
    callSessionGeneration &+= 1
    didSendInCurrentCall = false
    if let unread = unreadReceivedEmotion {
      emotionCallState = .receivedCall(unread)
      analytics.track(event: "emotion_call_opened", properties: ["mode": "received"])
      latestReceivedEmotion = unread.markedRead()
      if let updated = try? await emotionFetcher.markEmotionRead(id: unread.id) {
        if latestReceivedEmotion?.id == unread.id {
          latestReceivedEmotion = updated
        }
      }
    } else {
      emotionCallState = .send
      analytics.track(event: "emotion_call_opened", properties: ["mode": "send"])
    }
  }

  /// 감정 통화 오버레이에서 감정 버튼을 눌렀을 때 전송한다. 요청 중 중복 탭은 무시한다.
  public func sendEmotionFromCall(_ type: EmotionType) async {
    guard emotionCallState.isPresented, !isSendingEmotion else { return }
    let session = callSessionGeneration
    let previousState = emotionCallState
    let receivedItem: EmotionItem? =
      if case .receivedCall(let item) = previousState { item } else { nil }
    let source: EmotionSendSource = receivedItem != nil ? .callReply : .callSend
    let isSameAsReceived = receivedItem?.type == type

    isSendingEmotion = true
    defer { isSendingEmotion = false }

    do {
      let sent = try await emotionFetcher.sendEmotion(type: type, replyToId: receivedItem?.id)
      latestSentEmotion = sent
      if let receivedItem, latestReceivedEmotion?.id == receivedItem.id,
        latestReceivedEmotion?.isUnread == true
      {
        latestReceivedEmotion = receivedItem.markedRead()
      }
      if session == callSessionGeneration {
        didSendInCurrentCall = true
        emotionCallState = .sent(type)
      }
      analytics.track(
        event: "emotion_sent",
        properties: [
          "emotion_type": type.analyticsValue,
          "source": source.rawValue,
          "is_same_as_received": isSameAsReceived ? "true" : "false",
        ]
      )
    } catch is CancellationError {
      return
    } catch {
      if session == callSessionGeneration {
        emotionCallState = previousState
      }
      toast = HomeToast(message: "마음을 보내지 못했어요. 다시 시도해 주세요.", style: .error)
      analytics.track(
        event: "emotion_send_failed",
        properties: [
          "emotion_type": type.analyticsValue,
          "source": source.rawValue,
        ]
      )
    }
  }

  public func closeEmotionCall(method: EmotionCallCloseMethod) {
    guard emotionCallState.isPresented else { return }
    callSessionGeneration &+= 1
    let didSend = didSendInCurrentCall
    emotionCallState = .closed
    didSendInCurrentCall = false
    analytics.track(
      event: "emotion_call_closed",
      properties: [
        "close_method": method.rawValue,
        "did_send": didSend ? "true" : "false",
      ]
    )
  }

  /// 홈 말풍선 `나도 보내기` 탭 시 답장 바텀시트를 연다.
  public func openEmotionReplySheet() {
    guard !isEmotionReplySheetPresented, let unread = unreadReceivedEmotion else { return }
    isEmotionReplySheetPresented = true
    analytics.track(
      event: "emotion_reply_sheet_opened",
      properties: ["received_emotion_type": unread.type.analyticsValue]
    )
  }

  /// 답장 바텀시트에서 감정을 선택해 전송한다. 성공 시 시트를 닫고 배지 해제·말풍선·토스트를 갱신한다.
  public func sendEmotionFromReplySheet(_ type: EmotionType) async {
    guard isEmotionReplySheetPresented, !isSendingEmotion, let unread = unreadReceivedEmotion else {
      return
    }
    let isSameAsReceived = unread.type == type
    isSendingEmotion = true
    defer { isSendingEmotion = false }

    do {
      let sent = try await emotionFetcher.sendEmotion(type: type, replyToId: unread.id)
      latestSentEmotion = sent
      if latestReceivedEmotion?.id == unread.id, latestReceivedEmotion?.isUnread == true {
        latestReceivedEmotion = unread.markedRead()
      }
      isEmotionReplySheetPresented = false
      repliedEmotionBubbleText = "나도 '\(type.label) \(type.emoji)' 보냈어!"
      toast = HomeToast(
        message: "\(partnerName)에게 '\(type.label)'를 보냈어요",
        style: .success
      )
      analytics.track(
        event: "emotion_sent",
        properties: [
          "emotion_type": type.analyticsValue,
          "source": EmotionSendSource.replySheet.rawValue,
          "is_same_as_received": isSameAsReceived ? "true" : "false",
        ]
      )
    } catch is CancellationError {
      return
    } catch {
      toast = HomeToast(message: "마음을 보내지 못했어요. 다시 시도해 주세요.", style: .error)
      analytics.track(
        event: "emotion_send_failed",
        properties: [
          "emotion_type": type.analyticsValue,
          "source": EmotionSendSource.replySheet.rawValue,
        ]
      )
    }
  }

  public func closeEmotionReplySheet(method: HomeSheetCloseMethod) {
    guard isEmotionReplySheetPresented else { return }
    isEmotionReplySheetPresented = false
    analytics.track(
      event: "emotion_reply_sheet_closed",
      properties: ["close_method": method.rawValue]
    )
  }

  public func dismissToast() {
    toast = nil
  }

  // MARK: - UT 로컬 플로우 액션

  public func completeOnboarding() {
    isOnboardingPresented = false
  }

  public func skipOnboarding() {
    isOnboardingPresented = false
  }

  public func replayOnboarding() {
    isUTSettingsPresented = false
    onboardingSessionId &+= 1
    isOnboardingPresented = true
  }

  public func selectHomeVariant(_ variant: HomeVariant) {
    homeVariant = variant
    isUTSettingsPresented = false
    selectedTab = .home
  }

  public func selectVariantBFilter(_ filter: UTRecordCountFilter) {
    variantBRecordFilter = filter
  }

  public func selectDiaryDay(_ day: Int) {
    selectedDiaryDay = day
  }

  public func openUTSettings() {
    isUTSettingsPresented = true
  }

  public func closeUTSettings() {
    isUTSettingsPresented = false
  }

  public func openHighlightDetail(targetId: String) {
    if let matched = journalRecords.first(where: { $0.id == targetId }) {
      selectedRecordForDetail = matched
    } else {
      selectedRecordForDetail = journalRecords.first
    }
  }

  public func openRecordDetail(_ record: UTJournalRecord) {
    selectedRecordForDetail = record
  }

  public func closeRecordDetail() {
    selectedRecordForDetail = nil
  }

  public func openTodayQuestionFromDetail() {
    selectedRecordForDetail = nil
    todayQuestionSheetMode = hasAnsweredTodayQuestion ? .reveal : .compose
  }

  public func openTodayQuestion(for action: TodayQuestionAction) {
    switch action {
    case .answer:
      todayQuestionSheetMode = .compose
    case .view:
      todayQuestionSheetMode = .reveal
    case .nudge:
      toast = HomeToast(message: "\(partnerName)를 콕 찔렀어요!", style: .success)
    }
  }

  public func submitTodayQuestionAnswer(_ answer: String, attachPhoto: Bool = true) {
    let trimmed = answer.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }
    myTodayQuestionAnswer = trimmed
    myTodayQuestionHasPhoto = attachPhoto
    let updatedQuestion = TodayQuestion(
      number: UTSampleData.todayQuestionNumber,
      content: UTSampleData.todayQuestionContent,
      myAnswered: true,
      partnerAnswered: true
    )
    questionCard = .loaded(updatedQuestion)
    todayQuestionSheetMode = .reveal

    let questionRecord = UTJournalRecord(
      id: "ut-record-question-23",
      authorName: "\(myName) & \(partnerName)",
      isMine: false,
      kind: .question,
      bodyText: "\(myName): \(trimmed)\n\(partnerName): \(partnerTodayQuestionAnswer)",
      samplePhoto: attachPhoto ? .date : nil,
      questionNumber: UTSampleData.todayQuestionNumber,
      questionPrompt: UTSampleData.todayQuestionContent,
      emotionTags: ["설렘"],
      timelineTime: "방금",
      timeLabel: "방금 전",
      dayOfMonth: selectedDiaryDay
    )

    if let index = journalRecords.firstIndex(where: { $0.id == "ut-record-question-23" }) {
      journalRecords[index] = questionRecord
    } else {
      journalRecords.insert(questionRecord, at: 0)
    }
  }

  public func toggleQuestionReaction(_ reaction: UTQuestionReaction) {
    if selectedQuestionReactions.contains(reaction) {
      selectedQuestionReactions.remove(reaction)
    } else {
      selectedQuestionReactions.insert(reaction)
    }
  }

  public func addQuestionComment(_ comment: String) {
    let trimmed = comment.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }
    todayQuestionComments.append(trimmed)
  }

  public func closeTodayQuestionSheet() {
    todayQuestionSheetMode = nil
  }

  public func openPhotoCompose() {
    isPhotoComposePresented = true
  }

  public func closePhotoCompose() {
    isPhotoComposePresented = false
  }

  public func submitPhotoRecord(photo: UTSamplePhoto, caption: String) {
    submitPhotoRecords(photos: [photo], caption: caption, asTodayQuestionAnswer: false)
  }

  public func submitPhotoRecords(
    photos: [UTSamplePhoto],
    caption: String,
    asTodayQuestionAnswer: Bool
  ) {
    guard let primaryPhoto = photos.first else { return }
    let trimmed = caption.trimmingCharacters(in: .whitespacesAndNewlines)
    let body = trimmed.isEmpty ? primaryPhoto.defaultCaption : trimmed

    let newRecord = UTJournalRecord(
      id: UUID().uuidString,
      authorName: myName,
      isMine: true,
      kind: .photo,
      bodyText: body,
      samplePhoto: primaryPhoto,
      photos: photos,
      questionNumber: asTodayQuestionAnswer ? UTSampleData.todayQuestionNumber : nil,
      questionPrompt: asTodayQuestionAnswer ? UTSampleData.todayQuestionContent : nil,
      emotionTags: ["설렘"],
      locationLabel: "동네 골목",
      timelineTime: "방금",
      timeLabel: "방금 전",
      dayOfMonth: selectedDiaryDay
    )
    journalRecords.insert(newRecord, at: 0)

    if asTodayQuestionAnswer {
      myTodayQuestionAnswer = body
      myTodayQuestionHasPhoto = true
      questionCard = .loaded(
        TodayQuestion(
          number: UTSampleData.todayQuestionNumber,
          content: UTSampleData.todayQuestionContent,
          myAnswered: true,
          partnerAnswered: true
        )
      )
    }

    isPhotoComposePresented = false
    selectedTab = .record
    toast = HomeToast(
      message: asTodayQuestionAnswer ? "오늘의 질문 답변과 사진을 남겼어요!" : "오늘의 콩닥을 남겼어요!",
      style: .success
    )
  }
}
