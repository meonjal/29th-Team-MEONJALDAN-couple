import Foundation

/// UT용 홈 시안 선택 (시안 A: 캐릭터 중심, 시안 B: 기록 중심).
public enum HomeVariant: String, CaseIterable, Equatable, Sendable {
  case variantA
  case variantB

  public var title: String {
    switch self {
    case .variantA: "시안 A"
    case .variantB: "시안 B"
    }
  }
}

/// 홈 시안 B에서 기록 개수별 레이아웃을 비교하기 위한 UT 필터 칩.
public enum UTRecordCountFilter: String, CaseIterable, Equatable, Sendable, Identifiable {
  case zero
  case one
  case three
  case all

  public var id: String { rawValue }

  public var title: String {
    switch self {
    case .zero: "0개"
    case .one: "1개"
    case .three: "3개"
    case .all: "전체"
    }
  }

  public func apply(to records: [UTJournalRecord]) -> [UTJournalRecord] {
    switch self {
    case .zero: []
    case .one: Array(records.prefix(1))
    case .three: Array(records.prefix(3))
    case .all: records
    }
  }
}

/// 실제 피그마 사진 자산 3종 (`ut_date`, `ut_hill`, `ut_sheep`).
public enum UTSamplePhoto: String, CaseIterable, Equatable, Sendable, Identifiable, Codable {
  case date
  case hill
  case sheep

  public var id: String { rawValue }

  public var assetName: String {
    switch self {
    case .date: "ut_date"
    case .hill: "ut_hill"
    case .sheep: "ut_sheep"
    }
  }

  public var title: String {
    switch self {
    case .date: "데이트 한 컷"
    case .hill: "초록 언덕"
    case .sheep: "초원 위 양"
    }
  }

  public var defaultCaption: String {
    switch self {
    case .date: "오늘 데이트하다가 네 생각나서 찍었어!"
    case .hill: "여기 어딘지 맞혀봐! 날씨 너무 좋아서 찍었어"
    case .sheep: "얘 너 닮았어 ㅋㅋ 초원 위에서 뛰어노는 게 너무 귀여웠어"
    }
  }

  /// 사진 추가 시 순차적으로 제안하는 순서 (`ut_date` 기본 → `ut_hill` → `ut_sheep` → `ut_date`).
  public static let addSequence: [UTSamplePhoto] = [.date, .hill, .sheep, .date]
}

public enum UTRecordKind: String, Equatable, Sendable, Codable {
  case photo
  case text
  case voice
  case question

  public var badgeTitle: String {
    switch self {
    case .photo: "사진"
    case .text: "글"
    case .voice: "음성"
    case .question: "오늘의 질문"
    }
  }

  public var symbolName: String {
    switch self {
    case .photo: "camera.fill"
    case .text: "doc.text.fill"
    case .voice: "waveform"
    case .question: "questionmark.bubble.fill"
    }
  }
}

/// 온보딩 성향 설문 4가지 캐릭터 유형.
public enum UTCharacterType: String, CaseIterable, Equatable, Sendable, Identifiable, Codable {
  case rabbit
  case bear
  case cat
  case puppy

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .rabbit: "토끼"
    case .bear: "곰"
    case .cat: "고양이"
    case .puppy: "강아지"
    }
  }

  public var attachmentLabel: String {
    switch self {
    case .rabbit: "불안형"
    case .bear: "안정형"
    case .cat: "회피형"
    case .puppy: "표현형"
    }
  }

  public var title: String {
    "\(displayName) (\(attachmentLabel))"
  }

  public var subtitle: String {
    switch self {
    case .rabbit:
      "작은 신호도 놓치지 않고 마음을 확인받고 싶어 하는 섬세한 타입이에요.\n자주 마음을 나누면 금세 안심하고 더 다정해져요."
    case .bear:
      "서로를 믿고 편안하게 기다려 줄 줄 아는 든든한 타입이에요.\n흔들리지 않는 따뜻함으로 연인에게 안정감을 줘요."
    case .cat:
      "나만의 속도와 공간을 소중히 여기는 독립적인 타입이에요.\n천천히 다가갈수록 깊은 진심을 보여주는 매력이 있어요."
    case .puppy:
      "좋아하는 마음을 숨기지 않고 솔직하게 전하는 사랑꾼 타입이에요.\n표현할수록 더 커지는 애정으로 매일을 설레게 만들어요."
    }
  }

  public var traits: [String] {
    switch self {
    case .rabbit: ["#섬세함", "#확인러", "#다정함"]
    case .bear: ["#든든함", "#편안함", "#믿음직"]
    case .cat: ["#독립적", "#신중함", "#은근다정"]
    case .puppy: ["#직진표현", "#사랑꾼", "#솔직함"]
    }
  }

  public var emoji: String {
    switch self {
    case .rabbit: "🐰"
    case .bear: "🐻"
    case .cat: "🐱"
    case .puppy: "🐶"
    }
  }
}

public struct UTOnboardingOption: Identifiable, Equatable, Sendable {
  public let id: String
  public let text: String
  public let characterType: UTCharacterType

  public init(questionId: Int, text: String, characterType: UTCharacterType) {
    self.id = "\(questionId)-\(characterType.rawValue)"
    self.text = text
    self.characterType = characterType
  }
}

public struct UTOnboardingQuestion: Identifiable, Equatable, Sendable {
  public let id: Int
  public let title: String
  public let weight: Int
  public let options: [UTOnboardingOption]

  public var code: String { "Q\(id)" }

  public init(id: Int, title: String, weight: Int = 1, options: [UTOnboardingOption]) {
    self.id = id
    self.title = title
    self.weight = weight
    self.options = options
  }
}

public struct UTOnboardingResult: Equatable, Sendable {
  public let dominantType: UTCharacterType
  public let percentage: Int
  public let scores: [UTCharacterType: Int]

  public init(
    dominantType: UTCharacterType,
    percentage: Int,
    scores: [UTCharacterType: Int]
  ) {
    self.dominantType = dominantType
    self.percentage = percentage
    self.scores = scores
  }

  /// 1~7번 1점, 8번 2점. 동점 시 나중 질문에서 선택한 유형 우선.
  public static func calculate(
    questions: [UTOnboardingQuestion],
    answers: [Int: UTCharacterType]
  ) -> UTOnboardingResult {
    var scores: [UTCharacterType: Int] = [:]
    var lastPickedIndex: [UTCharacterType: Int] = [:]
    var totalWeight = 0

    for (index, question) in questions.enumerated() {
      guard let selected = answers[question.id] else { continue }
      scores[selected, default: 0] += question.weight
      lastPickedIndex[selected] = index
      totalWeight += question.weight
    }

    let dominant =
      UTCharacterType.allCases.max { lhs, rhs in
        let lhsScore = scores[lhs, default: 0]
        let rhsScore = scores[rhs, default: 0]
        if lhsScore != rhsScore {
          return lhsScore < rhsScore
        }
        return lastPickedIndex[lhs, default: -1] < lastPickedIndex[rhs, default: -1]
      } ?? .rabbit

    let topScore = scores[dominant, default: 0]
    let denominator = max(1, totalWeight)
    let percentage = Int((Double(topScore) / Double(denominator) * 100.0).rounded())

    return UTOnboardingResult(
      dominantType: dominant,
      percentage: percentage,
      scores: scores
    )
  }
}

/// 오늘의 질문 답변 공개 화면의 감정 반응 칩 5종.
public enum UTQuestionReaction: String, CaseIterable, Equatable, Sendable, Identifiable {
  case flutter
  case funny
  case touched
  case like
  case angry

  public var id: String { rawValue }

  public var emoji: String {
    switch self {
    case .flutter: "❤️"
    case .funny: "😆"
    case .touched: "🥹"
    case .like: "😊"
    case .angry: "😡"
    }
  }

  public var label: String {
    switch self {
    case .flutter: "설레"
    case .funny: "웃겨"
    case .touched: "감동"
    case .like: "좋아"
    case .angry: "화나"
    }
  }

  public var displayTitle: String {
    "\(emoji) \(label)"
  }
}

/// 홈 시안 B, 상세 시트, 기록 탭(일기장)에서 공용으로 쓰는 로컬 기록 모델.
public struct UTJournalRecord: Identifiable, Equatable, Sendable, Codable {
  public let id: String
  public let authorName: String
  public let isMine: Bool
  public let kind: UTRecordKind
  public let bodyText: String
  public let samplePhoto: UTSamplePhoto?
  public let photos: [UTSamplePhoto]
  public let localPhotos: [Data]
  public let voiceDuration: String?
  public let questionNumber: Int?
  public let questionPrompt: String?
  public let emotionTags: [String]
  public let locationLabel: String?
  public let timelineTime: String
  public let timeLabel: String
  public let dayOfMonth: Int

  public init(
    id: String,
    authorName: String,
    isMine: Bool,
    kind: UTRecordKind,
    bodyText: String,
    samplePhoto: UTSamplePhoto? = nil,
    photos: [UTSamplePhoto]? = nil,
    localPhotos: [Data] = [],
    voiceDuration: String? = nil,
    questionNumber: Int? = nil,
    questionPrompt: String? = nil,
    emotionTags: [String] = [],
    locationLabel: String? = nil,
    timelineTime: String = "15:42",
    timeLabel: String,
    dayOfMonth: Int = 4
  ) {
    self.id = id
    self.authorName = authorName
    self.isMine = isMine
    self.kind = kind
    self.bodyText = bodyText
    self.samplePhoto = samplePhoto ?? photos?.first
    self.localPhotos = localPhotos
    self.photos = photos ?? (samplePhoto.map { [$0] } ?? [])
    self.voiceDuration = voiceDuration
    self.questionNumber = questionNumber
    self.questionPrompt = questionPrompt
    self.emotionTags = emotionTags
    self.locationLabel = locationLabel
    self.timelineTime = timelineTime
    self.timeLabel = timeLabel
    self.dayOfMonth = dayOfMonth
  }
}

public enum UTQuestionSheetMode: Equatable, Sendable {
  case compose
  case reveal
}

/// 서버 연결이 없거나 API 호출이 실패해도 UT용 오늘의 질문을 항상 반환하는 폴백 어댑터.
public struct UTTodayQuestionFetcher: TodayQuestionFetching {
  private let primary: TodayQuestionFetching?
  private let fallback: TodayQuestionFetching

  public init(
    primary: TodayQuestionFetching? = nil,
    fallback: TodayQuestionFetching = PreviewTodayQuestionFetcher()
  ) {
    self.primary = primary
    self.fallback = fallback
  }

  public func fetchTodayQuestion() async throws -> TodayQuestion {
    if let primary, let fetched = try? await primary.fetchTodayQuestion() {
      return fetched
    }
    return try await fallback.fetchTodayQuestion()
  }
}

public struct UTDiaryDayItem: Identifiable, Equatable, Sendable {
  public let id: Int
  public let weekday: String
  public let day: Int

  public init(weekday: String, day: Int) {
    self.id = day
    self.weekday = weekday
    self.day = day
  }
}

public enum UTSampleData {
  public static let partnerName = "수지"
  public static let myName = "짱구"
  public static let todayQuestionNumber = 23
  public static let todayQuestionDateLabel = "12월 12일"
  public static let todayQuestionContent = "요즘 나를 가장 설레게 하는 순간은 언제야?"
  public static let partnerQuestionAnswer =
    "퇴근하고 너 만나러 가는 지하철 안! 창문에 비친 내 얼굴이 웃고 있어서 깜짝 놀랐잖아 ㅋㅋ"

  public static let diaryMonthTitle = "2026년 12월"
  public static let diaryWeekDays: [UTDiaryDayItem] = [
    UTDiaryDayItem(weekday: "일", day: 1),
    UTDiaryDayItem(weekday: "월", day: 2),
    UTDiaryDayItem(weekday: "화", day: 3),
    UTDiaryDayItem(weekday: "수", day: 4),
    UTDiaryDayItem(weekday: "목", day: 5),
    UTDiaryDayItem(weekday: "금", day: 6),
    UTDiaryDayItem(weekday: "토", day: 7),
  ]

  // 594:8712~594:9031. 보기 위치와 채점 유형은 문항마다 다르다.
  public static let onboardingQuestions: [UTOnboardingQuestion] = [
    UTOnboardingQuestion(
      id: 1,
      title: "연인의 답장이\n3시간째 없을 때 나는?",
      weight: 1,
      options: [
        UTOnboardingOption(questionId: 1, text: "무슨 일 있나 대화창을 자꾸 열어본다", characterType: .rabbit),
        UTOnboardingOption(questionId: 1, text: "바쁜가 보다 하고 내 할 일을 한다", characterType: .bear),
        UTOnboardingOption(questionId: 1, text: "나도 천천히 답하면 되니 오히려 편하다", characterType: .cat),
        UTOnboardingOption(questionId: 1, text: "보고 싶다고 하나 더 보낸다", characterType: .puppy),
      ]
    ),
    UTOnboardingQuestion(
      id: 2,
      title: "연인이 이성 친구와\n밥을 먹는다고 하면?",
      weight: 1,
      options: [
        UTOnboardingOption(questionId: 2, text: "맛있게 먹고 오라고 한다", characterType: .bear),
        UTOnboardingOption(questionId: 2, text: "질투 난다고 솔직하게 말한다", characterType: .puppy),
        UTOnboardingOption(questionId: 2, text: "누구인지, 언제 끝나는지 궁금하다", characterType: .rabbit),
        UTOnboardingOption(questionId: 2, text: "신경 쓰이지만 괜찮은 척한다", characterType: .cat),
      ]
    ),
    UTOnboardingQuestion(
      id: 3,
      title: "다툰 직후\n나는 어떻게 할까?",
      weight: 1,
      options: [
        UTOnboardingOption(questionId: 3, text: "일단 자리를 피하고 혼자 있고 싶다", characterType: .cat),
        UTOnboardingOption(questionId: 3, text: "멀어질까 봐 당장 풀고 싶다", characterType: .rabbit),
        UTOnboardingOption(questionId: 3, text: "서운한 점을 그 자리에서 다 말한다", characterType: .puppy),
        UTOnboardingOption(questionId: 3, text: "서로 진정한 뒤 차분히 이야기한다", characterType: .bear),
      ]
    ),
    UTOnboardingQuestion(
      id: 4,
      title: "연인에게 서운한 일이\n생겼을 때 나는?",
      weight: 1,
      options: [
        UTOnboardingOption(questionId: 4, text: "나 이거 서운했다고 바로 말한다", characterType: .puppy),
        UTOnboardingOption(questionId: 4, text: "말하지 않고 혼자 삭인다", characterType: .cat),
        UTOnboardingOption(questionId: 4, text: "그럴 수 있지 하고 넘긴다", characterType: .bear),
        UTOnboardingOption(questionId: 4, text: "알아줄 때까지 은근히 티를 낸다", characterType: .rabbit),
      ]
    ),
    UTOnboardingQuestion(
      id: 5,
      title: "연인이 주말에\n혼자 쉬고 싶다고 하면?",
      weight: 1,
      options: [
        UTOnboardingOption(questionId: 5, text: "푹 쉬라고 하고 나도 쉰다", characterType: .bear),
        UTOnboardingOption(questionId: 5, text: "나도 혼자 있을 수 있어 내심 반갑다", characterType: .cat),
        UTOnboardingOption(questionId: 5, text: "내가 뭘 잘못했나 생각한다", characterType: .rabbit),
        UTOnboardingOption(questionId: 5, text: "쉬는 동안에도 사랑한다고 남긴다", characterType: .puppy),
      ]
    ),
    UTOnboardingQuestion(
      id: 6,
      title: "사랑한다는 말을\n들으면 나는?",
      weight: 1,
      options: [
        UTOnboardingOption(questionId: 6, text: "쑥스러워서 말을 돌린다", characterType: .cat),
        UTOnboardingOption(questionId: 6, text: "두 배로 크게 돌려준다", characterType: .puppy),
        UTOnboardingOption(questionId: 6, text: "웃으면서 나도 그렇다고 한다", characterType: .bear),
        UTOnboardingOption(questionId: 6, text: "얼마나 사랑하는지 한 번 더 묻는다", characterType: .rabbit),
      ]
    ),
    UTOnboardingQuestion(
      id: 7,
      title: "기념일이\n다가오면 나는?",
      weight: 1,
      options: [
        UTOnboardingOption(questionId: 7, text: "편지와 깜짝 선물을 준비한다", characterType: .puppy),
        UTOnboardingOption(questionId: 7, text: "기억하고 있는지 슬쩍 떠본다", characterType: .rabbit),
        UTOnboardingOption(questionId: 7, text: "거창한 이벤트는 조금 부담스럽다", characterType: .cat),
        UTOnboardingOption(questionId: 7, text: "같이 맛있는 걸 먹으면 충분하다", characterType: .bear),
      ]
    ),
    UTOnboardingQuestion(
      id: 8,
      title: "연애할 때\n가장 나다운 말은?",
      weight: 2,
      options: [
        UTOnboardingOption(questionId: 8, text: "자주 확인받아야 마음이 놓여", characterType: .rabbit),
        UTOnboardingOption(questionId: 8, text: "나만의 시간이 꼭 필요해", characterType: .cat),
        UTOnboardingOption(questionId: 8, text: "마음은 표현해야 알 수 있어", characterType: .puppy),
        UTOnboardingOption(questionId: 8, text: "말하지 않아도 믿으니까 괜찮아", characterType: .bear),
      ]
    ),
  ]

  public static let initialRecords: [UTJournalRecord] = [
    UTJournalRecord(
      id: "diary-question-first-impression",
      authorName: "\(myName) & \(partnerName)",
      isMine: false,
      kind: .question,
      bodyText: "서로의 첫인상을 남겼어요. 각자의 답변을 확인해 보세요!",
      questionNumber: 12,
      questionPrompt: "상대방의 첫인상은?",
      emotionTags: ["설렘"],
      timelineTime: "00:00",
      timeLabel: "오늘 00:00",
      dayOfMonth: 4
    ),
    UTJournalRecord(
      id: "diary-2026-12-20",
      authorName: partnerName,
      isMine: false,
      kind: .photo,
      bodyText: "퇴근길에 만나서 찍은 우리 📸",
      samplePhoto: .date,
      photos: [.date],
      emotionTags: ["설렘", "고마움"],
      locationLabel: "동네 골목",
      timelineTime: "15:42",
      timeLabel: "오늘 15:42",
      dayOfMonth: 4
    ),
    UTJournalRecord(
      id: "diary-joint-alley",
      authorName: "\(myName) & \(partnerName)",
      isMine: false,
      kind: .photo,
      bodyText: "얘 너 닮았어 ㅋㅋ 초원 위에서 뛰어노는 게 너무 귀여웠어",
      samplePhoto: .sheep,
      photos: [.sheep, .hill],
      emotionTags: ["설렘"],
      locationLabel: "동네 골목",
      timelineTime: "15:42",
      timeLabel: "오늘 15:42",
      dayOfMonth: 4
    ),
    UTJournalRecord(
      id: "ut-record-voice-1",
      authorName: partnerName,
      isMine: false,
      kind: .voice,
      bodyText: "퇴근길에 잠깐 목소리 남겼어! 오늘 하루도 정말 수고 많았어",
      voiceDuration: "0:24",
      emotionTags: ["설렘"],
      timelineTime: "19:40",
      timeLabel: "어제 오후 07:40",
      dayOfMonth: 3
    ),
  ]
}
