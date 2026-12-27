import APIClient
import HomeFeature
import SwiftUI

@main
struct CoupleApp: App {
  private let analytics: AnalyticsTracking
  private let questionFetcher: TodayQuestionFetching
  private let emotionFetcher: EmotionFetching

  init() {
    // API 주소는 빌드 설정(API_BASE_URL)에서 Info.plist로 주입한다.
    if let baseURL = Bundle.main.object(forInfoDictionaryKey: "APIBaseURL") as? String {
      APIClientAPIConfiguration.shared.basePath = baseURL
    }
    let mixpanelToken = Bundle.main.object(forInfoDictionaryKey: "MixpanelToken") as? String
    self.analytics = MixpanelAnalyticsTracker(token: mixpanelToken)
    // 로그인 전에는 빌드 설정의 개발 사용자로 오늘의 질문을 부른다(ADR 0008).
    let devUserID = (Bundle.main.object(forInfoDictionaryKey: "DevUserID") as? String)
      .flatMap(UUID.init(uuidString:))
    self.questionFetcher =
      devUserID.map { APITodayQuestionFetcher(userId: $0) } as TodayQuestionFetching?
      ?? UnavailableTodayQuestionFetcher()
    self.emotionFetcher =
      devUserID.map { APIEmotionFetcher(userId: $0) } as EmotionFetching?
      ?? UnavailableEmotionFetcher()
  }

  var body: some Scene {
    WindowGroup {
      HomeView(
        viewModel: HomeViewModel(
          questionFetcher: questionFetcher,
          emotionFetcher: emotionFetcher,
          analytics: analytics
        )
      )
    }
  }
}
