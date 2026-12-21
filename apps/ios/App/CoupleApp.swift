import APIClient
import HomeFeature
import SwiftUI

@main
struct CoupleApp: App {
  private let analytics: AnalyticsTracking

  init() {
    // API 주소는 빌드 설정(API_BASE_URL)에서 Info.plist로 주입한다.
    if let baseURL = Bundle.main.object(forInfoDictionaryKey: "APIBaseURL") as? String {
      APIClientAPIConfiguration.shared.basePath = baseURL
    }
    let mixpanelToken = Bundle.main.object(forInfoDictionaryKey: "MixpanelToken") as? String
    self.analytics = MixpanelAnalyticsTracker(token: mixpanelToken)
  }

  var body: some Scene {
    WindowGroup {
      HomeView(viewModel: HomeViewModel(analytics: analytics))
    }
  }
}
