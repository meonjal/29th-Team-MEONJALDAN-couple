import SwiftUI

/// 캐릭터 에셋 키(`character_me`, `character_partner`)에 해당하는 이미지를 R2 CDN(캐시 포함)에서 표시한다.
/// 상대 프로필(`isPrimary == false`)은 `67×102` 둥근 카드(`radius 20`, `2px` 손그림 테두리, `bg/page` 배경)에
/// 얼굴 위쪽을 확대 크롭하여 표시한다.
public struct CharacterAvatarView: View {
  private let assetKey: String
  private let size: CGFloat
  private let isPrimary: Bool
  private let isHighlighted: Bool
  private let badgeIconName: String?
  @State private var is3DReady = false

  public init(
    assetKey: String,
    size: CGFloat,
    isPrimary: Bool = true,
    isHighlighted: Bool = false,
    badgeIconName: String? = nil
  ) {
    self.assetKey = assetKey
    self.size = size
    self.isPrimary = isPrimary
    self.isHighlighted = isHighlighted
    self.badgeIconName = badgeIconName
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
    ZStack {
      CoupleRemoteImage(assetKey: assetKey) { image in
        image
          .resizable()
          .scaledToFit()
          .frame(width: size, height: size)
      } placeholder: {
        // EmptyView에서는 CoupleRemoteImage의 `.task`가 실행되지 않아 이미지를 받지 못한다.
        Color.clear
          .frame(width: size, height: size)
      }
      .opacity(is3DReady ? 0 : 1)

      CoupleCharacter3DView(assetKey: assetKey) {
        is3DReady = true
      }
      .frame(width: size, height: size)
      .opacity(is3DReady ? 1 : 0)
    }
    .animation(.easeOut(duration: 0.25), value: is3DReady)
    .onChange(of: assetKey) { _, _ in
      is3DReady = false
    }
  }

  private var partnerCardAvatar: some View {
    let cardWidth: CGFloat = 67
    let cardHeight: CGFloat = 102
    let shape = WobblyRoundedRectangle(
      cornerRadius: Tokens.radiusXl,
      amplitude: 1.0,
      wavelength: 6.5,
      seed: 1.3
    )

    return ZStack(alignment: .center) {
      shape.fill(Tokens.colorBgPage)

      CoupleRemoteImage(assetKey: assetKey) { image in
        image
          .resizable()
          .scaledToFill()
          .frame(width: 162, height: 162)
          .offset(y: 46)
      } placeholder: {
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
      shape.stroke(
        isHighlighted ? Tokens.colorBorderBrand : Tokens.colorIconPrimary,
        style: StrokeStyle(lineWidth: 2, lineJoin: .round)
      )
    )
    .overlay(alignment: .bottomTrailing) {
      if let badgeIconName {
        CoupleOriginalIcon(assetName: badgeIconName, fallbackSystemName: "heart.fill")
          .frame(width: 24, height: 24)
          .padding(Tokens.spacingXxs)
          .background(Circle().fill(Tokens.colorBgSurface))
          .offset(x: Tokens.spacingXs, y: Tokens.spacingXs)
      }
    }
  }
}
