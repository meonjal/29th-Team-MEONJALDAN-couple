import Foundation
import SwiftUI

#if canImport(UIKit)
  import UIKit
#endif

/// 명세: packages/design-tokens/components/CoupleRemoteImage.md
/// Cloudflare R2 (`kongdak-assets`) CDN URL 해석기.
public enum CoupleRemoteAssets {
  public static let defaultBaseURL = "https://kongdak-cdn.meonjal.app"

  public static var baseURL: String {
    if let configured = Bundle.main.object(forInfoDictionaryKey: "AssetCDNBaseURL") as? String {
      let cleaned = normalizeBaseURL(configured)
      if !cleaned.isEmpty {
        return cleaned
      }
    }
    return defaultBaseURL
  }

  public static func url(for assetKey: String, baseURL: String = Self.baseURL) -> URL? {
    resolve(assetKey: assetKey, baseURL: baseURL) { key in
      switch key {
      case "character_me": "characters/bunny/avatar.png"
      case "character_partner": "characters/cat/avatar.png"
      default: key.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
      }
    }
  }

  public static func modelUrl(for assetKey: String, baseURL: String = Self.baseURL) -> URL? {
    resolve(assetKey: assetKey, baseURL: baseURL) { key in
      switch key {
      case "character_me": "characters/bunny/model-v1.bin"
      case "character_partner": "characters/cat/model-v1.bin"
      default: key.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
      }
    }
  }

  private static func resolve(
    assetKey: String,
    baseURL: String,
    mapRelativePath: (String) -> String
  ) -> URL? {
    let trimmed = assetKey.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return nil }

    let normalizedBase = normalizeBaseURL(baseURL)
    guard let base = URL(string: normalizedBase), let allowedHost = base.host else {
      return nil
    }

    if trimmed.contains("://") {
      guard let absolute = URL(string: trimmed),
        absolute.scheme?.lowercased() == "https",
        absolute.host?.lowercased() == allowedHost.lowercased()
      else {
        return nil
      }
      return absolute
    }

    let relativePath = mapRelativePath(trimmed)
    guard !relativePath.isEmpty else { return nil }
    return URL(string: "\(normalizedBase)/\(relativePath)")
  }

  private static func normalizeBaseURL(_ raw: String) -> String {
    raw.trimmingCharacters(in: .whitespacesAndNewlines)
      .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
  }
}

#if canImport(UIKit)
  private final class CoupleRemoteImageLoader: @unchecked Sendable {
    static let shared = CoupleRemoteImageLoader()

    private let maxResponseBytes = 10 * 1024 * 1024
    private let memoryCache: NSCache<NSURL, UIImage>
    private let session: URLSession

    private init() {
      let cache = NSCache<NSURL, UIImage>()
      cache.countLimit = 32
      cache.totalCostLimit = 32 * 1024 * 1024
      self.memoryCache = cache

      let config = URLSessionConfiguration.default
      config.urlCache = URLCache(
        memoryCapacity: 20 * 1024 * 1024,
        diskCapacity: 100 * 1024 * 1024,
        diskPath: "couple_cdn_cache"
      )
      config.requestCachePolicy = .returnCacheDataElseLoad
      config.timeoutIntervalForRequest = 10
      self.session = URLSession(configuration: config)
    }

    func cached(for url: URL) -> Image? {
      memoryCache.object(forKey: url as NSURL).map(Image.init(uiImage:))
    }

    func load(url: URL) async -> Image? {
      if let hit = cached(for: url) { return hit }

      var request = URLRequest(url: url)
      request.cachePolicy = .returnCacheDataElseLoad

      do {
        let (data, response) = try await session.data(for: request)
        guard !Task.isCancelled,
          let http = response as? HTTPURLResponse,
          (200..<300).contains(http.statusCode),
          data.count <= maxResponseBytes
        else {
          return nil
        }

        let decoded: UIImage? = await Task.detached(priority: .utility) {
          guard let raw = UIImage(data: data) else { return nil }
          return raw.preparingForDisplay() ?? raw
        }.value

        guard !Task.isCancelled, let uiImage = decoded else { return nil }
        let pixelCost = Int(
          uiImage.size.width * uiImage.scale * uiImage.size.height * uiImage.scale * 4)
        memoryCache.setObject(uiImage, forKey: url as NSURL, cost: max(pixelCost, 1))
        return Image(uiImage: uiImage)
      } catch {
        return nil
      }
    }
  }
#endif

/// 명세: packages/design-tokens/components/CoupleRemoteImage.md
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
    #if canImport(UIKit)
      if let url = CoupleRemoteAssets.url(for: assetKey),
        let cached = CoupleRemoteImageLoader.shared.cached(for: url)
      {
        _loadedImage = State(initialValue: cached)
      }
    #endif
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
      #if canImport(UIKit)
        guard CoupleBundledImage.load(named: assetKey) == nil,
          let url = CoupleRemoteAssets.url(for: assetKey)
        else {
          loadedImage = nil
          return
        }
        if let cached = CoupleRemoteImageLoader.shared.cached(for: url) {
          loadedImage = cached
          return
        }
        loadedImage = nil
        let fetched = await CoupleRemoteImageLoader.shared.load(url: url)
        guard !Task.isCancelled else { return }
        loadedImage = fetched
      #else
        loadedImage = nil
      #endif
    }
  }
}
