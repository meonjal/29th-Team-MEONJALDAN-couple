import SwiftUI

/// 명세: packages/design-tokens/components/SpeechBubble.md
public struct SpeechBubble: View {
  private let message: String
  private let ctaLabel: String?
  private let onCtaTap: (() -> Void)?

  public init(
    message: String,
    ctaLabel: String? = nil,
    onCtaTap: (() -> Void)? = nil
  ) {
    self.message = message
    self.ctaLabel = ctaLabel
    self.onCtaTap = onCtaTap
  }

  public var body: some View {
    let ctaShape = WobblyRoundedRectangle(
      cornerRadius: Tokens.radiusFull,
      amplitude: 0.65,
      wavelength: 5.5,
      seed: 2.7
    )

    let bubble = HStack(spacing: Tokens.spacingSm) {
      Text(message)
        .font(CoupleFont.font(.gaeguBold, size: Tokens.fontSizeBody))
        .foregroundStyle(Tokens.colorTextBubble)
        .lineLimit(1)
        .padding(.leading, Tokens.spacingSm)
        .padding(.trailing, ctaLabel == nil ? Tokens.spacingSm : 0)

      if let ctaLabel {
        Text(ctaLabel)
          .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeLabel))
          .foregroundStyle(Tokens.colorTextInverse)
          .lineLimit(1)
          .fixedSize(horizontal: true, vertical: false)
          .padding(.horizontal, Tokens.spacingCompact)
          .padding(.vertical, Tokens.spacingXs)
          .frame(minWidth: 45, minHeight: 26)
          .background(ctaShape.fill(Tokens.colorBgInverse))
          .overlay(ctaShape.stroke(Tokens.colorBgInverse, lineWidth: 1))
      }
    }
    .padding(Tokens.spacingXs)
    .frame(minHeight: 34)
    .background(Tokens.colorBgSurface)
    .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusFull))

    VStack(alignment: .leading, spacing: 0) {
      if let onCtaTap, let ctaLabel {
        Button(action: onCtaTap) {
          bubble.frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(message) \(ctaLabel)")
      } else {
        bubble
      }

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
    .shadow(color: Tokens.colorShadowBubble, radius: 3, x: 0, y: 4)
  }
}
