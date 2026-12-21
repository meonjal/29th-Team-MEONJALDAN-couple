import Foundation
import SwiftUI

#if canImport(UIKit)
  import UIKit
#endif

/// Cloudflare R2 (`kongdak-assets`) CDN URL 해석기.
public enum CoupleRemoteAssets {
  public static let defaultBaseURL = "https://kongdak-cdn.meonjal.app"

  public static var baseURL: String {
    if let configured = Bundle.main.object(forInfoDictionaryKey: "ASSET_CDN_BASE_URL") as? String,
      !configured.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    {
      return configured.trimmingCharacters(in: .whitespacesAndNewlines)
        .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }
    return defaultBaseURL
  }

  public static func url(for assetKey: String, baseURL: String = Self.baseURL) -> URL? {
    let trimmed = assetKey.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return nil }
    if trimmed.hasPrefix("https://") || trimmed.hasPrefix("http://") {
      return URL(string: trimmed)
    }
    let relativePath: String =
      switch trimmed {
      case "character_me": "characters/bunny/avatar.png"
      case "character_partner": "characters/cat/avatar.png"
      default: trimmed.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
      }
    return URL(string: "\(baseURL)/\(relativePath)")
  }
}

@MainActor
private enum CoupleRemoteImageCache {
  private static var memory: [URL: Image] = [:]

  private static let session: URLSession = {
    let config = URLSessionConfiguration.default
    config.urlCache = URLCache(
      memoryCapacity: 20 * 1024 * 1024,
      diskCapacity: 100 * 1024 * 1024,
      diskPath: "couple_cdn_cache"
    )
    config.requestCachePolicy = .returnCacheDataElseLoad
    config.timeoutIntervalForRequest = 10
    return URLSession(configuration: config)
  }()

  static func cached(for url: URL) -> Image? {
    memory[url]
  }

  static func load(url: URL) async -> Image? {
    if let hit = memory[url] { return hit }
    #if canImport(UIKit)
      var request = URLRequest(url: url)
      request.cachePolicy = .returnCacheDataElseLoad
      do {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
          let uiImage = UIImage(data: data)
        else {
          return nil
        }
        let image = Image(uiImage: uiImage)
        memory[url] = image
        return image
      } catch {
        return nil
      }
    #else
      return nil
    #endif
  }
}

/// 번들 에셋이 있으면 우선 표시하고, 없으면 R2 CDN에서 디스크·메모리 캐시와 함께 비동기 로드한다.
public struct CoupleRemoteImage<Content: View, Placeholder: View>: View {
  private let assetKey: String
  private let content: (Image) -> Content
  private let placeholder: () -> Placeholder

  @State private var loadedImage: Image?

  public init(
    assetKey: String,
    @ViewBuilder content: @escaping (Image) -> Content,
    @ViewBuilder placeholder: @escaping () -> Placeholder
  ) {
    self.assetKey = assetKey
    self.content = content
    self.placeholder = placeholder
    if let url = CoupleRemoteAssets.url(for: assetKey),
      let cached = CoupleRemoteImageCache.cached(for: url)
    {
      _loadedImage = State(initialValue: cached)
    }
  }

  public var body: some View {
    Group {
      if let bundled = CoupleBundledImage.load(named: assetKey) {
        content(bundled)
      } else if let loadedImage {
        content(loadedImage)
      } else {
        placeholder()
      }
    }
    .task(id: assetKey) {
      guard CoupleBundledImage.load(named: assetKey) == nil,
        let url = CoupleRemoteAssets.url(for: assetKey)
      else { return }
      if let cached = CoupleRemoteImageCache.cached(for: url) {
        loadedImage = cached
        return
      }
      if let fetched = await CoupleRemoteImageCache.load(url: url) {
        loadedImage = fetched
      }
    }
  }
}
