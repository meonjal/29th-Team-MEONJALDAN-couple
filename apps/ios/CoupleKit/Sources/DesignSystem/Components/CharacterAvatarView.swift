import SwiftUI

#if canImport(UIKit)
  import UIKit
#endif

/// 캐릭터 에셋 키(`character_me`, `character_partner`)에 해당하는 번들 이미지를 표시한다.
/// 상대 프로필(`isPrimary == false`)은 `67×102` 둥근 카드(`radius 20`, `2px gray/900` 테두리, `bg/page` 배경)에
/// 얼굴 위쪽을 확대 크롭하여 표시한다.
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
    if isPrimary {
      primaryAvatar
    } else {
      partnerCardAvatar
    }
  }

  @ViewBuilder
  private var primaryAvatar: some View {
    if let bundledImage = loadBundledImage(named: assetKey) {
      bundledImage
        .resizable()
        .scaledToFit()
        .frame(width: size, height: size)
    } else {
      placeholder(width: size, height: size)
    }
  }

  private var partnerCardAvatar: some View {
    let cardWidth: CGFloat = 67
    let cardHeight: CGFloat = 102
    let shape = RoundedRectangle(cornerRadius: Tokens.radiusXl)

    return ZStack(alignment: .top) {
      shape.fill(Tokens.colorBgPage)

      if let bundledImage = loadBundledImage(named: assetKey) {
        bundledImage
          .resizable()
          .scaledToFill()
          .frame(width: cardWidth * 1.45, height: cardHeight * 1.45, alignment: .top)
          .offset(y: Tokens.spacingXs)
      } else {
        Image(systemName: "heart.circle.fill")
          .resizable()
          .scaledToFit()
          .frame(width: 34, height: 34)
          .foregroundStyle(Tokens.colorIconSecondary)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .accessibilityHidden(true)
      }
    }
    .frame(width: cardWidth, height: cardHeight)
    .clipShape(shape)
    .overlay(
      shape.stroke(Tokens.colorGray900, lineWidth: 2)
    )
  }

  private func placeholder(width: CGFloat, height: CGFloat) -> some View {
    ZStack {
      Circle()
        .fill(Tokens.colorBgSurface)
        .shadow(color: Tokens.colorShadowBubble, radius: 6, x: 0, y: 4)
      Image(systemName: "face.smiling.inverse")
        .resizable()
        .scaledToFit()
        .frame(width: width * 0.48, height: height * 0.48)
        .foregroundStyle(Tokens.colorTextBubble)
    }
    .frame(width: width, height: height)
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
