import APIClient
import DesignSystem
import Foundation

/// 우리 커플의 오늘 질문과 두 사람의 답변 여부. `GET /api/questions/today`의 응답이다.
public struct TodayQuestion: Equatable, Sendable {
  public let number: Int
  public let content: String
  public let myAnswered: Bool
  public let partnerAnswered: Bool

  public init(number: Int, content: String, myAnswered: Bool, partnerAnswered: Bool) {
    self.number = number
    self.content = content
    self.myAnswered = myAnswered
    self.partnerAnswered = partnerAnswered
  }

  /// 카드 버튼이 할 일. 내가 아직 답하지 않았으면 답하기, 나만 답했으면 콕 찌르기, 둘 다 답했으면 보러가기.
  public var action: TodayQuestionAction {
    switch (myAnswered, partnerAnswered) {
    case (false, _): .answer
    case (true, false): .nudge
    case (true, true): .view
    }
  }

  public func status(partnerName: String) -> String {
    switch (myAnswered, partnerAnswered) {
    case (false, false): "아직 아무도 답하지 않았어요"
    case (false, true): "\(partnerName)\(partnerName.hasFinalConsonant ? "이가" : "가") 먼저 답했어요!"
    case (true, false): "\(partnerName)\(partnerName.hasFinalConsonant ? "은" : "는") 아직 고민 중이에요"
    case (true, true): "둘 다 답했어요!"
    }
  }

  public func card(partnerName: String) -> RecordSheetQuestion {
    RecordSheetQuestion(
      number: number,
      status: status(partnerName: partnerName),
      content: content,
      actionTitle: action.title,
      actionStyle: action == .view ? .secondary : .primary
    )
  }
}

public enum TodayQuestionAction: String, Equatable, Sendable {
  case answer
  case nudge
  case view

  public var title: String {
    switch self {
    case .answer: "답하기"
    case .nudge: "콕 찌르기"
    case .view: "보러가기"
    }
  }
}

/// 시트의 질문 카드 상태. 불러오지 못하면 카드를 숨기고 나머지 시트는 그대로 쓴다.
public enum TodayQuestionCardState: Equatable, Sendable {
  case loading
  case loaded(TodayQuestion)
  case hidden
}

/// 오늘의 질문 조회. 테스트에서 가짜 구현으로 바꿀 수 있게 프로토콜로 둔다.
public protocol TodayQuestionFetching: Sendable {
  func fetchTodayQuestion() async throws -> TodayQuestion
}

/// 미리보기·서버 없는 개발용 어댑터.
public struct PreviewTodayQuestionFetcher: TodayQuestionFetching {
  public init() {}

  public func fetchTodayQuestion() async throws -> TodayQuestion {
    TodayQuestion(
      number: 23,
      content: "요즘 나를 가장 설레게 하는 순간은 언제야?",
      myAnswered: false,
      partnerAnswered: true
    )
  }
}

/// 생성된 APIClient로 user-api를 부르는 어댑터.
/// 로그인 전에는 `X-User-Id` 헤더로 사용자를 구분한다(ADR 0008). 로그인이 생기면 토큰 주입으로 바꾼다.
public struct APITodayQuestionFetcher: TodayQuestionFetching {
  private let userId: UUID

  public init(userId: UUID) {
    self.userId = userId
  }

  public func fetchTodayQuestion() async throws -> TodayQuestion {
    let data = try await QuestionAPI.getTodayQuestion(xUserId: userId).data
    return TodayQuestion(
      number: data.number,
      content: data.content,
      myAnswered: data.myAnswered,
      partnerAnswered: data.partnerAnswered
    )
  }
}

/// 사용자 ID가 없어 질문을 부를 수 없을 때 쓴다. 카드는 숨겨진다.
public struct UnavailableTodayQuestionFetcher: TodayQuestionFetching {
  public struct Unavailable: Error {}

  public init() {}

  public func fetchTodayQuestion() async throws -> TodayQuestion {
    throw Unavailable()
  }
}

extension String {
  /// 마지막 글자가 받침 있는 한글이면 true. "지민" → true, "수지" → false. 한글이 아니면 false.
  var hasFinalConsonant: Bool {
    guard let scalar = unicodeScalars.last, (0xAC00...0xD7A3).contains(scalar.value) else {
      return false
    }
    return (scalar.value - 0xAC00) % 28 != 0
  }
}
