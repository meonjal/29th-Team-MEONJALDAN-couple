import SwiftUI

/// 명세: packages/design-tokens/components/CoupleToast.md
public enum CoupleToastStyle: Equatable, Sendable {
  case success
  case error
}

public struct CoupleToast: View {
  private let message: String
  private let style: CoupleToastStyle

  public init(message: String, style: CoupleToastStyle = .success) {
    self.message = message
    self.style = style
  }

  public var body: some View {
    HStack(spacing: Tokens.spacingSm) {
      if style == .success {
        CoupleOriginalIcon(
          assetName: "ic_check_circle",
          fallbackSystemName: "checkmark.circle.fill"
        )
        .frame(width: 18, height: 18)
      } else {
        Image(systemName: "exclamationmark.circle.fill")
          .resizable()
          .scaledToFit()
          .frame(width: 18, height: 18)
          .foregroundStyle(Tokens.colorStatusDanger)
      }

      Text(message)
        .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeSubhead))
        .foregroundStyle(Tokens.colorTextInverse)
        .lineLimit(1)
        .truncationMode(.tail)
    }
    .padding(.horizontal, Tokens.spacingMd)
    .padding(.vertical, Tokens.spacingCompact)
    .background(Capsule().fill(Tokens.colorBgToast))
    .shadow(color: Tokens.colorShadowBubble, radius: 4, x: 0, y: 2)
  }
}
