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
    VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: Tokens.spacingSm) {
        Text(message)
          .font(CoupleFont.font(.gaeguBold, size: Tokens.fontSizeBody))
          .foregroundStyle(Tokens.colorTextBubble)
          .lineLimit(1)
          .padding(.leading, Tokens.spacingSm)

        Button(action: onCtaTap) {
          Text(ctaLabel)
            .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeLabel))
            .foregroundStyle(Tokens.colorTextInverse)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, Tokens.spacingCompact)
            .padding(.vertical, Tokens.spacingXs)
            .background(Tokens.colorBgInverse)
            .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusFull))
        }
        .buttonStyle(.plain)
      }
      .padding(Tokens.spacingXs)
      .background(Tokens.colorBgSurface)
      .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusFull))

      HStack(alignment: .bottom, spacing: Tokens.spacingXs) {
        Circle()
          .fill(Tokens.colorBgSurface)
          .frame(width: 8, height: 8)
        Circle()
          .fill(Tokens.colorBgSurface)
          .frame(width: 5, height: 5)
      }
      .padding(.leading, Tokens.spacingMl)
      .padding(.top, Tokens.spacingXs)
    }
    .shadow(color: Tokens.colorShadowBubble, radius: 6, x: 0, y: 4)
  }
}
