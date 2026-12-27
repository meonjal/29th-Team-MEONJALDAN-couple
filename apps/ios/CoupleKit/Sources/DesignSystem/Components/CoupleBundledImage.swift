import SwiftUI

#if canImport(UIKit)
  import UIKit
#endif

/// 앱 메인 번들에 포함된 이미지 에셋을 플랫폼에 안전하게 로드한다.
/// macOS 단위 테스트 등 UIKit이 없는 환경에서는 `nil`을 반환해 SF Symbol 폴백으로 자연스럽게 이어진다.
public enum CoupleBundledImage {
  public static func load(named name: String) -> Image? {
    #if canImport(UIKit)
      guard let image = UIImage(named: name, in: .main, compatibleWith: nil) else {
        return nil
      }
      return Image(uiImage: image)
    #else
      return nil
    #endif
  }
}

/// 번들 SVG/이미지 아이콘을 template 모드로 표시하고, 에셋이 없으면 SF Symbol로 폴백한다.
public struct CoupleTemplateIcon: View {
  private let assetName: String
  private let fallbackSystemName: String

  public init(assetName: String, fallbackSystemName: String) {
    self.assetName = assetName
    self.fallbackSystemName = fallbackSystemName
  }

  public var body: some View {
    if let bundled = CoupleBundledImage.load(named: assetName) {
      bundled
        .renderingMode(.template)
        .resizable()
        .scaledToFit()
    } else {
      Image(systemName: fallbackSystemName)
        .resizable()
        .scaledToFit()
    }
  }
}

/// 번들 멀티컬러 SVG/이미지 아이콘을 원본 색 그대로 표시하고, 에셋이 없으면 SF Symbol로 폴백한다.
public struct CoupleOriginalIcon: View {
  private let assetName: String
  private let fallbackSystemName: String

  public init(assetName: String, fallbackSystemName: String) {
    self.assetName = assetName
    self.fallbackSystemName = fallbackSystemName
  }

  public var body: some View {
    if let bundled = CoupleBundledImage.load(named: assetName) {
      bundled
        .renderingMode(.original)
        .resizable()
        .scaledToFit()
    } else {
      Image(systemName: fallbackSystemName)
        .resizable()
        .scaledToFit()
    }
  }
}
