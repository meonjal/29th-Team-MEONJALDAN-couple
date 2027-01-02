import APIClient
import HomeFeature
import SwiftUI

@main
struct CoupleApp: App {
  private let analytics: AnalyticsTracking
  private let questionFetcher: TodayQuestionFetching
  private let emotionFetcher: EmotionFetching

  private let sessionStore: UTSessionStore?

  init() {
    #if DEBUG
      if ProcessInfo.processInfo.arguments.contains("-ut-screenshots") {
        analytics = NoopAnalyticsTracker()
        questionFetcher = PreviewTodayQuestionFetcher()
        emotionFetcher = PreviewEmotionFetcher()
        sessionStore = nil
        return
      }
    #endif
    sessionStore = UTSessionStore()
    // API 주소는 빌드 설정(API_BASE_URL)에서 Info.plist로 주입한다.
    if let baseURL = Bundle.main.object(forInfoDictionaryKey: "APIBaseURL") as? String {
      APIClientAPIConfiguration.shared.basePath = baseURL
    }
    let mixpanelToken = Bundle.main.object(forInfoDictionaryKey: "MixpanelToken") as? String
    self.analytics = MixpanelAnalyticsTracker(token: mixpanelToken)
    // 로그인 전에는 빌드 설정의 개발 사용자로 오늘의 질문을 부른다(ADR 0008).
    let devUserID = (Bundle.main.object(forInfoDictionaryKey: "DevUserID") as? String)
      .flatMap(UUID.init(uuidString:))
    // UT 시나리오에서는 서버 연결이 없거나 API 호출이 실패해도 로컬 오늘의 질문/감정이 동작하도록 폴백을 연결한다.
    let apiQuestionFetcher: TodayQuestionFetching? = devUserID.map {
      APITodayQuestionFetcher(userId: $0)
    }
    self.questionFetcher = UTTodayQuestionFetcher(
      primary: apiQuestionFetcher,
      fallback: PreviewTodayQuestionFetcher()
    )
    self.emotionFetcher =
      devUserID.map { APIEmotionFetcher(userId: $0) } as EmotionFetching?
      ?? PreviewEmotionFetcher()
  }

  var body: some Scene {
    WindowGroup {
      HomeView(
        viewModel: HomeViewModel(
          questionFetcher: questionFetcher,
          emotionFetcher: emotionFetcher,
          analytics: analytics,
          sessionStore: sessionStore
        )
      )
    }
  }
}
