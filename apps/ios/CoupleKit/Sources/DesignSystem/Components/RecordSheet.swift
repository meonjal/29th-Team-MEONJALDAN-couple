import SwiftUI

/// 명세: packages/design-tokens/components/RecordSheet.md
public struct RecordSheetQuestion: Equatable, Sendable {
  public enum ActionStyle: Equatable, Sendable {
    case primary
    case secondary
  }

  public let number: Int
  public let status: String
  public let content: String
  public let actionTitle: String
  public let actionStyle: ActionStyle

  public init(
    number: Int,
    status: String,
    content: String,
    actionTitle: String,
    actionStyle: ActionStyle
  ) {
    self.number = number
    self.status = status
    self.content = content
    self.actionTitle = actionTitle
    self.actionStyle = actionStyle
  }
}

public enum RecordSheetQuestionState: Equatable, Sendable {
  case loading
  case loaded(RecordSheetQuestion)
  case hidden
}

public struct RecordSheetItem: Identifiable, Equatable, Sendable {
  public let id: String
  public let title: String
  public let iconName: String
  public let fallbackSystemName: String
  public let iconSize: CGFloat
  public let accessibilityLabel: String

  public init(
    id: String,
    title: String,
    iconName: String,
    fallbackSystemName: String,
    iconSize: CGFloat,
    accessibilityLabel: String
  ) {
    self.id = id
    self.title = title
    self.iconName = iconName
    self.fallbackSystemName = fallbackSystemName
    self.iconSize = iconSize
    self.accessibilityLabel = accessibilityLabel
  }
}

public struct RecordSheet: View {
  private let question: RecordSheetQuestionState
  private let items: [RecordSheetItem]
  private let onQuestionAction: () -> Void
  private let onSelectItem: (RecordSheetItem) -> Void

  public init(
    question: RecordSheetQuestionState,
    items: [RecordSheetItem],
    onQuestionAction: @escaping () -> Void,
    onSelectItem: @escaping (RecordSheetItem) -> Void
  ) {
    self.question = question
    self.items = items
    self.onQuestionAction = onQuestionAction
    self.onSelectItem = onSelectItem
  }

  public var body: some View {
    VStack(spacing: Tokens.spacingLg) {
      Capsule()
        .fill(Tokens.colorBgMuted)
        .frame(width: 36, height: 4)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 0) {
        Text("오늘은 뭘 남겨볼까요?")
          .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeHeading))
          .foregroundStyle(Tokens.colorTextTitle)
          .frame(minHeight: 28)
          .padding(.bottom, Tokens.spacingCompact)
          .accessibilityAddTraits(.isHeader)

        questionCard
      }
      .frame(maxWidth: .infinity, alignment: .leading)

      VStack(alignment: .leading, spacing: Tokens.spacingMd) {
        Text("자유롭게 남기기")
          .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeSubhead))
          .foregroundStyle(Tokens.colorTextSecondary)

        HStack(alignment: .top, spacing: 0) {
          ForEach(items) { item in
            itemButton(item)
              .frame(maxWidth: .infinity)
          }
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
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

  @ViewBuilder
  private var questionCard: some View {
    switch question {
    case .hidden:
      EmptyView()
    case .loading:
      cardContainer {
        VStack(alignment: .leading, spacing: Tokens.spacingXs) {
          skeletonBar(width: 160, height: 20)
          skeletonBar(width: 220, height: 24)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("오늘의 질문을 불러오는 중")
    case .loaded(let card):
      cardContainer { loadedCard(card) }
    }
  }

  private func loadedCard(_ card: RecordSheetQuestion) -> some View {
    HStack(alignment: .bottom, spacing: Tokens.spacingCompact) {
      VStack(alignment: .leading, spacing: Tokens.spacingXs) {
        HStack(spacing: Tokens.spacingSm) {
          Text("#\(card.number)")
            .font(CoupleFont.font(.gaeguBold, size: Tokens.fontSizeBody))
            .foregroundStyle(Tokens.colorTextBrand)
          Text(card.status)
            .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeSubhead))
            .foregroundStyle(Tokens.colorTextSecondary)
            .lineLimit(1)
        }
        .frame(minHeight: 24)

        Text(card.content)
          .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeSubtitle))
          .foregroundStyle(Tokens.colorTextPrimary)
          .lineSpacing(26 - Tokens.fontSizeSubtitle)
          .lineLimit(2)
          .truncationMode(.tail)
          .fixedSize(horizontal: false, vertical: true)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)

      Button(action: onQuestionAction) {
        Text(card.actionTitle)
          .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeSubhead))
          .foregroundStyle(
            card.actionStyle == .primary ? Tokens.colorTextInverse : Tokens.colorTextSecondary
          )
          .lineLimit(1)
          .fixedSize()
          .frame(minHeight: 20)
          .padding(.horizontal, Tokens.spacingMd)
          .padding(.vertical, Tokens.spacingSm)
          .background(
            Capsule().fill(
              card.actionStyle == .primary ? Tokens.colorBgInverse : Tokens.colorBgMuted
            )
          )
      }
      .buttonStyle(.plain)
      .accessibilityLabel(card.actionTitle)
    }
  }

  private func cardContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
    let shape = WobblyRoundedRectangle(
      cornerRadius: Tokens.radiusXl,
      amplitude: 1.0,
      wavelength: 6.5,
      seed: 4.1
    )
    return content()
      .padding(Tokens.spacingMd)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(shape.fill(Tokens.colorBgSurface))
      .overlay(shape.stroke(Tokens.colorBorderBrand, lineWidth: 2))
  }

  private func skeletonBar(width: CGFloat, height: CGFloat) -> some View {
    Capsule()
      .fill(Tokens.colorBgMuted)
      .frame(width: width, height: height)
  }

  private func itemButton(_ item: RecordSheetItem) -> some View {
    Button {
      onSelectItem(item)
    } label: {
      VStack(spacing: Tokens.spacingSm) {
        CoupleTemplateIcon(assetName: item.iconName, fallbackSystemName: item.fallbackSystemName)
          .foregroundStyle(Tokens.colorIconPrimary)
          .frame(width: item.iconSize, height: item.iconSize)
          .frame(width: 64, height: 64)
          .background(Circle().fill(Tokens.colorBgPage))
        Text(item.title)
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeSubhead))
          .foregroundStyle(Tokens.colorTextPrimary)
          .lineLimit(1)
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(item.accessibilityLabel)
    .accessibilityAddTraits(.isButton)
  }
}
