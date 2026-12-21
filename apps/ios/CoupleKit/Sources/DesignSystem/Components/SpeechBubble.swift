import SwiftUI

/// 명세: packages/design-tokens/components/SpeechBubble.md
public struct SpeechBubble: View {
  private let message: String
  private let ctaLabel: String
  private let onCtaTap: () -> Void

  public init(
    message: String,
    ctaLabel: String,
    onCtaTap: @escaping () -> Void
  ) {
    self.message = message
    self.ctaLabel = ctaLabel
    self.onCtaTap = onCtaTap
  }

  public var body: some View {
    VStack(spacing: Tokens.spacingXs) {
      HStack(spacing: Tokens.spacingCompact) {
        Text(message)
          .font(CoupleFont.font(.gaeguBold, size: Tokens.fontSizeSubhead))
          .foregroundStyle(Tokens.colorTextBubble)
          .multilineTextAlignment(.leading)

        Button(action: onCtaTap) {
          Text(ctaLabel)
            .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeCaption))
            .foregroundStyle(Tokens.colorTextInverse)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, Tokens.spacingCompact)
            .padding(.vertical, Tokens.spacingXs)
            .background(Tokens.colorBgInverse)
            .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusFull))
            .overlay(
              RoundedRectangle(cornerRadius: Tokens.radiusFull)
                .stroke(Tokens.colorGray900, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
      }
      .padding(.horizontal, Tokens.spacingMd)
      .padding(.vertical, Tokens.spacingCompact)
      .background(Tokens.colorBgSurface)
      .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusXl))

      VStack(spacing: Tokens.spacingXs) {
        Circle()
          .fill(Tokens.colorBgSurface)
          .frame(width: 8, height: 8)
        Circle()
          .fill(Tokens.colorBgSurface)
          .frame(width: 5, height: 5)
      }
    }
    .shadow(color: Tokens.colorShadowBubble, radius: 6, x: 0, y: 4)
  }
}
