import SwiftUI

#if canImport(UIKit)
  import UIKit
#endif

/// 캐릭터 에셋 키(`character_me`, `character_partner`)에 해당하는 번들 이미지를 표시한다.
/// 알 수 없는 키이거나 테스트 등 번들 이미지가 없는 환경에서는 디자인 토큰 기반 벡터 플레이스홀더를 표시한다.
public struct CharacterAvatarView: View {
  private let assetKey: String
  private let size: CGFloat
  private let isPrimary: Bool

  public init(assetKey: String, size: CGFloat, isPrimary: Bool = true) {
    self.assetKey = assetKey
    self.size = size
    self.isPrimary = isPrimary
  }

  public var body: some View {
    if let bundledImage = loadBundledImage(named: assetKey) {
      bundledImage
        .resizable()
        .scaledToFit()
        .frame(width: size, height: size)
    } else {
      placeholder
    }
  }

  private var placeholder: some View {
    ZStack {
      Circle()
        .fill(isPrimary ? Tokens.colorBgSurface : Tokens.colorBgMuted)
        .shadow(color: Tokens.colorShadowBubble, radius: 6, x: 0, y: 4)
      Image(systemName: isPrimary ? "face.smiling.inverse" : "heart.circle.fill")
        .resizable()
        .scaledToFit()
        .frame(width: size * 0.48, height: size * 0.48)
        .foregroundStyle(isPrimary ? Tokens.colorTextBubble : Tokens.colorIconSecondary)
    }
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }

  private func loadBundledImage(named name: String) -> Image? {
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
