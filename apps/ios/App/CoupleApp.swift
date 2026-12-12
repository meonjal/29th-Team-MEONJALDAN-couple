import APIClient
import HomeFeature
import SwiftUI

@main
struct CoupleApp: App {
  init() {
    // API 주소는 빌드 설정(API_BASE_URL)에서 Info.plist로 주입한다.
    if let baseURL = Bundle.main.object(forInfoDictionaryKey: "APIBaseURL") as? String {
      APIClientAPIConfiguration.shared.basePath = baseURL
    }
  }

  var body: some Scene {
    WindowGroup {
      HomeView()
    }
  }
}
