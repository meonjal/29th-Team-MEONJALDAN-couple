import Foundation
import Testing

@testable import HomeFeature

@MainActor
struct UTFlowTests {
  @Test func 홈에서만_제스처로_양방향_전환한다() async {
    let model = HomeViewModel()
    await model.load()
    model.toggleHomeVariant()
    #expect(model.homeVariant == .variantA)
    model.skipOnboarding()
    model.toggleHomeVariant()
    #expect(model.homeVariant == .variantB)
    model.toggleHomeVariant()
    #expect(model.homeVariant == .variantA)
    model.selectTab(.record)
    model.toggleHomeVariant()
    #expect(model.selectedTab == .record)
    #expect(model.homeVariant == .variantA)
    model.selectTab(.home)
    model.openUTSettings()
    #expect(!model.canSwitchHomeVariant)
    model.closeUTSettings()
    model.tapFab()
    #expect(!model.canSwitchHomeVariant)
    model.closeRecordMenu(method: .dim)
    model.openPhotoCompose()
    #expect(!model.canSwitchHomeVariant)
    model.closePhotoCompose()
    model.openTodayQuestion(for: .view)
    #expect(model.todayQuestionSheetMode == .compose)
    #expect(!model.canSwitchHomeVariant)
    model.closeTodayQuestionSheet()
    await model.openEmotionCall()
    #expect(!model.canSwitchHomeVariant)
    model.closeEmotionCall(method: .button)
    #expect(model.canSwitchHomeVariant)
  }

  @Test(arguments: HomeVariant.allCases)
  func 비교는_백그라운드를_제외하고_각각_10초(first: HomeVariant) {
    var comparison = HomeComparison(first: first)
    #expect(comparison.current == first)
    comparison.resume(at: 0)
    comparison.pause(at: 3)
    comparison.pause(at: 7)
    #expect(comparison.remaining == 7)
    comparison.resume(at: 100)
    let firstEnded = comparison.advance(at: 107)
    #expect(!firstEnded)
    #expect(comparison.current == first.other)
    comparison.resume(at: 107)
    let early = comparison.advance(at: 116)
    #expect(!early)
    comparison.resume(at: 116)
    let completed = comparison.advance(at: 117)
    #expect(completed)
  }

  @Test func 설문_보기순서와_가중치는_원본을_따른다() {
    let survey = UTSampleData.onboardingQuestions
    let order = survey.map { question in
      question.options.map {
        String(UTCharacterType.allCases.firstIndex(of: $0.characterType)! + 1)
      }.joined()
    }
    #expect(order == ["1234", "2413", "3142", "4321", "2314", "3421", "4132", "1342"])
    #expect(survey.map(\.weight) == [1, 1, 1, 1, 1, 1, 1, 2])
    let result = UTOnboardingResult.calculate(
      questions: survey,
      answers: [
        1: .cat, 2: .rabbit, 3: .rabbit, 4: .bear, 5: .bear, 6: .puppy, 7: .puppy, 8: .rabbit,
      ])
    #expect(result.dominantType == .rabbit)
    #expect(result.percentage == 44)
    let tied = UTOnboardingResult.calculate(
      questions: survey,
      answers: [1: .cat, 2: .cat, 3: .cat, 4: .bear, 5: .bear, 6: .puppy, 7: .rabbit, 8: .rabbit])
    #expect(tied.scores[.cat] == tied.scores[.rabbit])
    #expect(tied.dominantType == .rabbit)
  }

  @Test func 수지의_소식을_열고_전환해도_읽음과_내_답변을_유지한다() async throws {
    let model = HomeViewModel(showOnboardingOnStart: false)
    await model.load()
    let highlight = try #require(model.consumeHighlight())
    model.openHighlightDetail(targetId: highlight.targetId)
    let record = try #require(model.selectedRecordForDetail)
    #expect(record.authorName == "수지")
    #expect(!record.isMine)
    #expect(record.bodyText == "퇴근길에 만나서 찍은 우리 📸")
    #expect(!model.canSwitchHomeVariant)
    model.openTodayQuestionFromDetail()
    #expect(model.todayQuestionSheetMode == .compose)
    model.submitTodayQuestionAnswer("   ")
    #expect(!model.hasAnsweredTodayQuestion)
    model.submitTodayQuestionAnswer("  산책하는 시간  ")
    model.submitTodayQuestionAnswer("중복 제출")
    #expect(model.todayQuestionSheetMode == .reveal)
    #expect(!model.myTodayQuestionHasPhoto)
    model.closeTodayQuestionSheet()
    model.toggleHomeVariant()
    await model.load()
    model.openTodayQuestion(for: .answer)
    #expect(model.todayQuestionSheetMode == .reveal)
    #expect(model.myTodayQuestionAnswer == "산책하는 시간")
    #expect(model.homeVariant == .variantB)
    #expect(model.consumeHighlight() == nil)
  }

  @Test func 글과_사진을_기기에_저장하고_다음_참가자용으로_초기화한다() async throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let store = UTSessionStore(directory: directory)
    let model = HomeViewModel(sessionStore: store)
    await model.load()
    model.completeOnboarding(result: .bear)
    _ = model.consumeHighlight()
    model.submitTodayQuestionAnswer("데이트", image: Data([1]))
    model.closeTodayQuestionSheet()
    model.openComposer(.text)
    #expect(model.composer == .text)
    model.submitPhotoRecords(photos: [], caption: "  ", asTodayQuestionAnswer: false)
    #expect(model.composer == .text)
    let longText = String(repeating: "봄", count: 55)
    model.submitPhotoRecords(photos: [], caption: longText, asTodayQuestionAnswer: false)
    #expect(model.journalRecords.first?.kind == .text)
    #expect(model.journalRecords.first?.bodyText == longText)
    #expect(model.composer == nil)
    model.openComposer(.photo)
    let images = [Data([7, 8]), Data([9])]
    model.submitPhotoRecords(
      photos: [], caption: "", asTodayQuestionAnswer: false, localPhotos: images)
    let restored = HomeViewModel(sessionStore: store)
    await restored.load()
    #expect(!restored.isOnboardingPresented)
    #expect(restored.myTodayQuestionAnswer == "데이트")
    #expect(restored.myTodayQuestionHasPhoto)
    #expect(restored.journalRecords.first?.localPhotos == images)
    #expect(restored.journalRecords.first?.bodyText == "")
    #expect(restored.journalRecords[1].bodyText == longText)
    #expect(restored.consumeHighlight() == nil)
    restored.toggleHomeVariant()
    await restored.resetSession()
    #expect(restored.isOnboardingPresented)
    #expect(restored.homeVariant == .variantA)
    #expect(restored.journalRecords == UTSampleData.initialRecords)
    #expect(!restored.hasAnsweredTodayQuestion)
    #expect(try store.load() == UTSession())
    #expect(restored.consumeHighlight() != nil)
  }

  @Test func 저장에_실패하면_작성_화면을_유지한다() throws {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try Data().write(to: file)
    defer { try? FileManager.default.removeItem(at: file) }
    let model = HomeViewModel(sessionStore: UTSessionStore(directory: file))
    model.openComposer(.text)
    model.submitPhotoRecords(photos: [], caption: "다시 시도", asTodayQuestionAnswer: false)
    #expect(model.composer == .text)
    #expect(model.journalRecords == UTSampleData.initialRecords)
    #expect(model.toast?.style == .error)
  }

  @Test func 읽지_못하는_기존_기록은_초기화_전까지_덮어쓰지_않는다() async throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let store = UTSessionStore(directory: directory)
    try store.save(UTSession())
    let unreadable = Data("unknown format".utf8)
    try unreadable.write(to: store.file)
    let model = HomeViewModel(sessionStore: store)
    model.completeOnboarding(result: .rabbit)
    #expect(model.isOnboardingPresented)
    #expect(model.toast?.style == .error)
    #expect(try Data(contentsOf: store.file) == unreadable)
    await model.resetSession()
    model.completeOnboarding(result: .cat)
    #expect(try store.load().result == .cat)
  }

  @Test func 사진_답변은_첨부한_사본만_공개하고_중복_등록하지_않는다() async {
    let model = HomeViewModel(showOnboardingOnStart: false)
    await model.load()
    let images = (0..<4).map { Data([UInt8($0)]) }
    model.openComposer(.photo)
    model.submitPhotoRecords(
      photos: [], caption: "", asTodayQuestionAnswer: true, localPhotos: images + [Data([4])])
    #expect(!model.hasAnsweredTodayQuestion)
    #expect(model.composer == .photo)
    model.submitPhotoRecords(
      photos: [], caption: "", asTodayQuestionAnswer: true, localPhotos: images)
    #expect(model.hasAnsweredTodayQuestion)
    #expect(model.myAnswerRecord?.localPhotos == images)
    #expect(model.myAnswerRecord?.samplePhoto == nil)
    model.openTodayQuestion(for: .view)
    #expect(model.todayQuestionSheetMode == .reveal)
    model.submitTodayQuestionAnswer("중복 답변")
    #expect(model.journalRecords.count == UTSampleData.initialRecords.count + 1)
  }
}
