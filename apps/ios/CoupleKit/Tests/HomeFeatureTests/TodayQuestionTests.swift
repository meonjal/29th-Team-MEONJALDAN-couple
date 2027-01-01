import DesignSystem
import Testing

@testable import HomeFeature

private final class StubQuestionFetcher: TodayQuestionFetching, @unchecked Sendable {
  private var results: [Result<TodayQuestion, Error>]
  private(set) var callCount = 0

  init(_ results: [Result<TodayQuestion, Error>]) {
    self.results = results
  }

  func fetchTodayQuestion() async throws -> TodayQuestion {
    callCount += 1
    let next = results.count > 1 ? results.removeFirst() : results[0]
    return try next.get()
  }
}

private struct StaticHomeFetcher: HomeFetching {
  let partnerName: String

  func fetchHome() async throws -> HomeSummary {
    HomeSummary(
      myName: "짱구",
      partnerName: partnerName,
      daysTogether: 100,
      unreadNotificationCount: 0,
      myCharacterAssetKey: "character_me",
      partnerCharacterAssetKey: "character_partner",
      latestHighlight: nil
    )
  }
}

private struct Event: Equatable {
  let name: String
  let properties: [String: String]
}

private final class Spy: AnalyticsTracking, @unchecked Sendable {
  private(set) var events: [Event] = []
  func track(event: String, properties: [String: String]) {
    events.append(Event(name: event, properties: properties))
  }
}

private struct StubError: Error {}

private func question(my: Bool, partner: Bool) -> TodayQuestion {
  TodayQuestion(
    number: 23, content: "요즘 나를 가장 설레게 하는 순간은 언제야?", myAnswered: my, partnerAnswered: partner)
}

struct TodayQuestionCardTests {
  @Test(arguments: [
    (
      false, false, "#23 아직 아무도 답하지 않았어요", "답하기", RecordSheetQuestion.ActionStyle.primary,
      TodayQuestionAction.answer
    ),
    (false, true, "#23 수지가 먼저 답했어요!", "답하기", .primary, .answer),
    (true, false, "#23 수지는 아직 고민 중이에요", "콕 찌르기", .primary, .nudge),
    (true, true, "#23 둘 다 답했어요!", "보러가기", .secondary, .view),
  ])
  func 답변_상태에_따라_안내_문구와_버튼이_바뀐다(
    my: Bool, partner: Bool, expectedLine: String, title: String,
    style: RecordSheetQuestion.ActionStyle, action: TodayQuestionAction
  ) {
    let card = question(my: my, partner: partner).card(partnerName: "수지")

    #expect("#\(card.number) \(card.status)" == expectedLine)
    #expect(card.actionTitle == title)
    #expect(card.actionStyle == style)
    #expect(question(my: my, partner: partner).action == action)
  }

  @Test func 받침_있는_이름은_이가와_은을_붙인다() {
    #expect(question(my: false, partner: true).status(partnerName: "지민") == "지민이가 먼저 답했어요!")
    #expect(question(my: true, partner: false).status(partnerName: "지민") == "지민은 아직 고민 중이에요")
  }
}

@MainActor
struct HomeRecordSheetTests {
  @Test func FAB로_시트를_열면_카드가_loading이고_질문을_불러오면_loaded가_된다() async {
    let fetcher = StubQuestionFetcher([.success(question(my: false, partner: true))])
    let viewModel = HomeViewModel(
      fetcher: StaticHomeFetcher(partnerName: "수지"), questionFetcher: fetcher)

    #expect(viewModel.tapFab())
    #expect(viewModel.questionCard == .loading)

    await viewModel.loadTodayQuestion()

    #expect(viewModel.questionCard == .loaded(question(my: false, partner: true)))
  }

  @Test func 질문_API가_실패하면_카드를_숨기고_시트는_열린_채다() async {
    let viewModel = HomeViewModel(questionFetcher: StubQuestionFetcher([.failure(StubError())]))

    viewModel.tapFab()
    await viewModel.loadTodayQuestion()

    #expect(viewModel.questionCard == .hidden)
    #expect(viewModel.isRecordMenuExpanded)
    #expect(viewModel.selectRecordAction(.voice))
  }

  @Test func 시트를_열_때마다_질문을_다시_부른다() async {
    let fetcher = StubQuestionFetcher([
      .success(question(my: false, partner: false)),
      .success(question(my: true, partner: false)),
    ])
    let viewModel = HomeViewModel(questionFetcher: fetcher)

    viewModel.tapFab()
    await viewModel.loadTodayQuestion()
    viewModel.closeRecordMenu(method: .dim)
    viewModel.tapFab()
    await viewModel.loadTodayQuestion()

    #expect(fetcher.callCount == 2)
    #expect(viewModel.questionCard == .loaded(question(my: true, partner: false)))
  }

  @Test(arguments: [HomeRecordMenuCloseMethod.dim, .drag, .back])
  func 닫는_방법이_close_method에_기록된다(method: HomeRecordMenuCloseMethod) {
    let spy = Spy()
    let viewModel = HomeViewModel(analytics: spy)

    viewModel.tapFab()
    viewModel.closeRecordMenu(method: method)
    viewModel.closeRecordMenu(method: method)

    #expect(viewModel.isRecordMenuExpanded == false)
    #expect(
      spy.events.filter { $0.name == "home_record_menu_closed" } == [
        Event(name: "home_record_menu_closed", properties: ["close_method": method.rawValue])
      ])
  }

  @Test func 카드_버튼을_누르면_시트가_닫히고_이벤트가_한_번_기록된다() async {
    let spy = Spy()
    let viewModel = HomeViewModel(
      questionFetcher: StubQuestionFetcher([.success(question(my: true, partner: false))]),
      analytics: spy
    )
    viewModel.tapFab()
    await viewModel.loadTodayQuestion()

    #expect(viewModel.selectQuestionAction() == .nudge)
    #expect(viewModel.selectQuestionAction() == nil)

    #expect(viewModel.isRecordMenuExpanded == false)
    #expect(
      spy.events.filter { $0.name == "today_question_card_clicked" } == [
        Event(
          name: "today_question_card_clicked",
          properties: ["action": "nudge", "question_number": "23"])
      ])
  }

  @Test func 카드가_없으면_카드_버튼은_무시된다() async {
    let spy = Spy()
    let viewModel = HomeViewModel(
      questionFetcher: StubQuestionFetcher([.failure(StubError())]), analytics: spy)
    viewModel.tapFab()
    await viewModel.loadTodayQuestion()

    #expect(viewModel.selectQuestionAction() == nil)
    #expect(viewModel.isRecordMenuExpanded)
    #expect(spy.events.allSatisfy { $0.name != "today_question_card_clicked" })
  }

  @Test(arguments: HomeRecordAction.allCases)
  func 기록_버튼은_action_값으로_기록되고_라벨이_있다(action: HomeRecordAction) {
    let spy = Spy()
    let viewModel = HomeViewModel(analytics: spy)
    viewModel.tapFab()

    #expect(viewModel.selectRecordAction(action))
    #expect(
      spy.events.last
        == Event(name: "home_record_action_selected", properties: ["action": action.rawValue]))
    #expect(action.accessibilityTitle == "\(action.title) 남기기")
  }

  @Test func 기록_버튼은_사진_낙서_텍스트_음성_순서다() {
    #expect(HomeRecordAction.allCases.map(\.rawValue) == ["photo", "doodle", "text", "voice"])
    #expect(HomeRecordAction.allCases.map(\.title) == ["사진", "낙서", "텍스트", "음성"])
  }

  @Test func 홈_요약의_상대_이름을_카드에_쓴다() async {
    let viewModel = HomeViewModel(fetcher: StaticHomeFetcher(partnerName: "수지"))
    #expect(viewModel.partnerName == "상대")
    await viewModel.load()
    #expect(viewModel.partnerName == "수지")
  }
}
