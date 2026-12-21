import SwiftUI

/// 캐릭터 에셋 키(`character_me`, `character_partner`)에 해당하는 이미지를 R2 CDN(캐시 포함)에서 표시한다.
/// 상대 프로필(`isPrimary == false`)은 `67×102` 둥근 카드(`radius 20`, `2px` 손그림 테두리, `bg/page` 배경)에
/// 얼굴 위쪽을 확대 크롭하여 표시한다.
public struct CharacterAvatarView: View {
  private let assetKey: String
  private let size: CGFloat
  private let isPrimary: Bool
  @State private var is3DReady = false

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
    ZStack {
      CoupleRemoteImage(assetKey: assetKey) { image in
        image
          .resizable()
          .scaledToFit()
          .frame(width: size, height: size)
      } placeholder: {
        placeholder(width: size, height: size)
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
      shape.stroke(Tokens.colorIconPrimary, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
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
}
