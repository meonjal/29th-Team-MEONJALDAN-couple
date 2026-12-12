import SwiftUI

/// 명세: packages/design-tokens/components/Button.md
public struct CoupleButton: View {
  public enum Variant: Sendable {
    case primary
    case secondary
  }

  private let title: String
  private let variant: Variant
  private let action: () -> Void

  public init(_ title: String, variant: Variant = .primary, action: @escaping () -> Void) {
    self.title = title
    self.variant = variant
    self.action = action
  }

  public var body: some View {
    Button(action: action) {
      Text(title)
        .font(.system(size: Tokens.fontSizeBody, weight: .semibold))
        .frame(maxWidth: .infinity)
        .padding(.vertical, Tokens.spacingMd)
        .foregroundStyle(variant == .primary ? Tokens.colorGray0 : Tokens.colorBrandDefault)
        .background(variant == .primary ? Tokens.colorBrandDefault : Tokens.colorBrandSubtle)
        .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusMd))
    }
    .buttonStyle(.plain)
  }
}
