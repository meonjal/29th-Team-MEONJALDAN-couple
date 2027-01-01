import SwiftUI

/// 명세: packages/design-tokens/components/EmotionCallOverlay.md
public struct EmotionOption: Identifiable, Equatable, Sendable {
  public let id: String
  public let label: String
  public let iconName: String
  public let fallbackSystemName: String
  public let accessibilityLabel: String

  public init(
    id: String,
    label: String,
    iconName: String,
    fallbackSystemName: String = "heart.fill",
    accessibilityLabel: String
  ) {
    self.id = id
    self.label = label
    self.iconName = iconName
    self.fallbackSystemName = fallbackSystemName
    self.accessibilityLabel = accessibilityLabel
  }
}

public typealias EmotionCallOption = EmotionOption

public struct EmotionCallOverlay: View {
  private let partnerName: String
  private let partnerAssetKey: String
  private let elapsedText: String
  private let subtitle: String
  private let bubbleText: String?
  private let options: [EmotionOption]
  private let selectedId: String?
  private let highlightedId: String?
  private let isSending: Bool
  private let onSelectOption: (EmotionOption) -> Void
  private let onClose: () -> Void

  public init(
    partnerName: String,
    partnerAssetKey: String,
    elapsedText: String,
    subtitle: String,
    bubbleText: String?,
    options: [EmotionOption],
    selectedId: String?,
    highlightedId: String?,
    isSending: Bool,
    onSelectOption: @escaping (EmotionOption) -> Void,
    onClose: @escaping () -> Void
  ) {
    self.partnerName = partnerName
    self.partnerAssetKey = partnerAssetKey
    self.elapsedText = elapsedText
    self.subtitle = subtitle
    self.bubbleText = bubbleText
    self.options = options
    self.selectedId = selectedId
    self.highlightedId = highlightedId
    self.isSending = isSending
    self.onSelectOption = onSelectOption
    self.onClose = onClose
  }

  public var body: some View {
    VStack(spacing: Tokens.spacingLg) {
      header
        .padding(.top, Tokens.spacingXl)

      Spacer()

      VStack(spacing: Tokens.spacingCompact) {
        if let bubbleText {
          SpeechBubble(message: bubbleText)
            .padding(.horizontal, Tokens.spacingMl)
        }

        CharacterAvatarView(
          assetKey: partnerAssetKey,
          size: 240,
          isPrimary: true
        )
      }

      Spacer()

      HStack(alignment: .top, spacing: Tokens.spacingSm) {
        ForEach(options) { option in
          emotionButton(option)
            .frame(maxWidth: .infinity)
        }
      }
      .padding(.horizontal, Tokens.spacingMd)

      Button(action: onClose) {
        CoupleTemplateIcon(assetName: "ic_close", fallbackSystemName: "xmark")
          .foregroundStyle(Tokens.colorIconInverse)
          .frame(width: 24, height: 24)
          .frame(width: 56, height: 56)
          .background(Circle().fill(Tokens.colorStatusDanger))
      }
      .buttonStyle(.plain)
      .accessibilityLabel("감정 통화 닫기")
      .padding(.bottom, Tokens.spacingXl)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Tokens.colorBgCallOverlay.ignoresSafeArea())
  }

  private var header: some View {
    VStack(spacing: Tokens.spacingSm) {
      HStack(spacing: Tokens.spacingXs) {
        Circle()
          .fill(Tokens.colorStatusSuccess)
          .frame(width: 8, height: 8)
        Text(elapsedText)
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeLabel))
          .foregroundStyle(Tokens.colorTextInverse)
          .monospacedDigit()
      }

      Text("\(partnerName)♥")
        .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeTitle))
        .foregroundStyle(Tokens.colorTextInverse)
        .lineLimit(1)
        .truncationMode(.tail)
        .padding(.horizontal, Tokens.spacingLg)

      Text(subtitle)
        .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeSubhead))
        .foregroundStyle(Tokens.colorTextInverse)
        .lineLimit(1)
        .truncationMode(.tail)
        .padding(.horizontal, Tokens.spacingLg)
    }
  }

  private func emotionButton(_ option: EmotionOption) -> some View {
    let isSelected = option.id == selectedId
    let isHighlighted = option.id == highlightedId
    let backgroundColor = isSelected ? Tokens.colorBgCallButtonSelected : Tokens.colorBgCallButton
    let borderColor: Color =
      isSelected
      ? Tokens.colorBorderSuccess
      : (isHighlighted ? Tokens.colorBorderBrand : Color.clear)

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
        .background(Circle().fill(backgroundColor))
        .overlay(
          Circle().stroke(borderColor, lineWidth: (isSelected || isHighlighted) ? 2 : 0)
        )

        Text(option.label)
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeCaption))
          .foregroundStyle(isSelected ? Tokens.colorStatusSuccess : Tokens.colorTextInverse)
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
