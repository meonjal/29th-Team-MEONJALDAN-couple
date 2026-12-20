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
    VStack(spacing: 0) {
      HStack(spacing: Tokens.spacingCompact) {
        Text(message)
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeSubhead))
          .foregroundStyle(Tokens.colorTextBubble)
          .multilineTextAlignment(.leading)

        Button(action: onCtaTap) {
          Text(ctaLabel)
            .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeCaption))
            .foregroundStyle(Tokens.colorTextPrimary)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, Tokens.spacingCompact)
            .padding(.vertical, Tokens.spacingXs)
            .background(Tokens.colorBgMuted)
            .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusFull))
        }
        .buttonStyle(.plain)
      }
      .padding(.horizontal, Tokens.spacingMd)
      .padding(.vertical, Tokens.spacingCompact)
      .background(Tokens.colorBgSurface)
      .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusXl))

      BubbleTail()
        .fill(Tokens.colorBgSurface)
        .frame(width: Tokens.spacingCompact, height: Tokens.spacingSm)
    }
    .shadow(color: Tokens.colorShadowBubble, radius: 6, x: 0, y: 4)
  }
}

private struct BubbleTail: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    path.move(to: CGPoint(x: rect.minX, y: rect.minY))
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
    path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
    path.closeSubpath()
    return path
  }
}
