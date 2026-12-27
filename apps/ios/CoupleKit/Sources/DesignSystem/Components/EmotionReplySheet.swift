import SwiftUI

/// 명세: packages/design-tokens/components/EmotionReplySheet.md
public typealias EmotionReplyOption = EmotionOption

public struct EmotionReplySheet: View {
  private let title: String
  private let options: [EmotionOption]
  private let highlightedId: String?
  private let isSending: Bool
  private let onSelectOption: (EmotionOption) -> Void

  public init(
    title: String,
    options: [EmotionOption],
    highlightedId: String?,
    isSending: Bool,
    onSelectOption: @escaping (EmotionOption) -> Void
  ) {
    self.title = title
    self.options = options
    self.highlightedId = highlightedId
    self.isSending = isSending
    self.onSelectOption = onSelectOption
  }

  public var body: some View {
    VStack(spacing: Tokens.spacingLg) {
      Capsule()
        .fill(Tokens.colorBgMuted)
        .frame(width: 36, height: 4)
        .accessibilityHidden(true)

      Text(title)
        .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeHeading))
        .foregroundStyle(Tokens.colorTextTitle)
        .lineLimit(1)
        .truncationMode(.tail)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityAddTraits(.isHeader)

      HStack(alignment: .top, spacing: Tokens.spacingSm) {
        ForEach(options) { option in
          optionButton(option)
            .frame(maxWidth: .infinity)
        }
      }
    }
    .padding(.top, Tokens.spacingCompact)
    .padding(.horizontal, Tokens.spacingMd)
    .padding(.bottom, Tokens.spacingXxl)
    .frame(maxWidth: .infinity)
    .background(
      UnevenRoundedRectangle(
        topLeadingRadius: Tokens.radiusXxl,
        topTrailingRadius: Tokens.radiusXxl
      )
      .fill(Tokens.colorBgSurface)
    )
  }

  private func optionButton(_ option: EmotionOption) -> some View {
    let isHighlighted = option.id == highlightedId
    return Button {
      onSelectOption(option)
    } label: {
      VStack(spacing: Tokens.spacingSm) {
        CoupleOriginalIcon(
          assetName: option.iconName,
          fallbackSystemName: option.fallbackSystemName
        )
        .frame(width: 32, height: 32)
        .frame(width: 64, height: 64)
        .background(Circle().fill(Tokens.colorBgPage))
        .overlay(
          Circle().stroke(
            isHighlighted ? Tokens.colorBorderBrand : Color.clear,
            lineWidth: isHighlighted ? 2 : 0
          )
        )

        Text(option.label)
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeLabel))
          .foregroundStyle(isHighlighted ? Tokens.colorTextBrand : Tokens.colorTextPrimary)
          .lineLimit(1)
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .disabled(isSending)
    .opacity(isSending ? 0.6 : 1)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(option.accessibilityLabel)
    .accessibilityAddTraits(.isButton)
  }
}
