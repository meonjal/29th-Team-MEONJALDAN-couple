import DesignSystem
import SwiftUI

public struct HomeView: View {
  @State private var viewModel: HomeViewModel
  private let onNotificationTap: () -> Void
  private let onMenuTap: () -> Void
  private let onSelectTab: (BottomNavTab) -> Void
  private let onFabTap: () -> Void
  private let onHighlightTap: (HomeHighlight) -> Void
  private let onRecordAction: (HomeRecordAction) -> Void
  private let onQuestionAction: (TodayQuestionAction) -> Void
  @State private var sheetDragOffset: CGFloat = 0

  public init(
    viewModel: HomeViewModel = HomeViewModel(),
    onNotificationTap: @escaping () -> Void = {},
    onMenuTap: @escaping () -> Void = {},
    onSelectTab: @escaping (BottomNavTab) -> Void = { _ in },
    onFabTap: @escaping () -> Void = {},
    onHighlightTap: @escaping (HomeHighlight) -> Void = { _ in },
    onRecordAction: @escaping (HomeRecordAction) -> Void = { _ in },
    onQuestionAction: @escaping (TodayQuestionAction) -> Void = { _ in }
  ) {
    _viewModel = State(initialValue: viewModel)
    self.onNotificationTap = onNotificationTap
    self.onMenuTap = onMenuTap
    self.onSelectTab = onSelectTab
    self.onFabTap = onFabTap
    self.onHighlightTap = onHighlightTap
    self.onRecordAction = onRecordAction
    self.onQuestionAction = onQuestionAction
  }

  public var body: some View {
    ZStack {
      VStack(spacing: 0) {
        TopNavBar(
          unreadNotificationCount: unreadNotificationCount,
          onNotificationTap: onNotificationTap,
          onMenuTap: onMenuTap
        )

        content
          .frame(maxWidth: .infinity, maxHeight: .infinity)

        BottomNavBar(
          selectedTab: viewModel.selectedTab,
          onSelectTab: { tab in
            viewModel.selectTab(tab)
            onSelectTab(tab)
          },
          onFabTap: {
            let expanded = withAnimation(.spring(duration: 0.22)) {
              viewModel.tapFab()
            }
            if expanded {
              sheetDragOffset = 0
              onFabTap()
              Task { await viewModel.loadTodayQuestion() }
            }
          }
        )
      }
      .background(Tokens.colorBgPage.ignoresSafeArea())

      if viewModel.isRecordMenuExpanded {
        Tokens.colorBgDim
          .ignoresSafeArea()
          .contentShape(Rectangle())
          .onTapGesture { closeSheet(.dim) }
          .accessibilityLabel("남기기 시트 닫기")
          .accessibilityAddTraits(.isButton)
          .transition(.opacity)
          .zIndex(1)

        recordSheet
          .transition(.move(edge: .bottom))
          .zIndex(2)
      }
    }
    .task { await viewModel.load() }
  }

  private var unreadNotificationCount: Int {
    if case .loaded(let summary) = viewModel.state {
      return summary.unreadNotificationCount
    }
    return 0
  }

  @ViewBuilder
  private var content: some View {
    switch viewModel.state {
    case .loading:
      loadingView
    case .loaded(let summary):
      loadedView(summary)
    case .failed:
      failedView
    }
  }

  private var loadingView: some View {
    VStack(spacing: Tokens.spacingMd) {
      ProgressView()
        .tint(Tokens.colorIconPrimary)
      Text("홈 정보를 불러오는 중이에요")
        .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeSubhead))
        .foregroundStyle(Tokens.colorTextSecondary)
    }
    .padding(Tokens.spacingLg)
  }

  private func loadedView(_ summary: HomeSummary) -> some View {
    VStack(spacing: Tokens.spacingLg) {
      HStack(alignment: .top) {
        VStack(spacing: Tokens.spacingXs) {
          CharacterAvatarView(
            assetKey: summary.partnerCharacterAssetKey,
            size: 64,
            isPrimary: false
          )
          Text("\(summary.partnerName)♥")
            .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeCaption))
            .foregroundStyle(Tokens.colorTextTitle)
        }

        Spacer()

        VStack(alignment: .trailing, spacing: Tokens.spacingXs) {
          Text("\(summary.myName) ♥ \(summary.partnerName)")
            .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeSubtitle))
            .foregroundStyle(Tokens.colorTextTitle)
            .lineLimit(1)
          Text("함께한 지 D+\(summary.daysTogether)")
            .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeTitle))
            .foregroundStyle(Tokens.colorTextTitle)
            .lineLimit(1)
        }
      }
      .padding(.horizontal, Tokens.spacingMl)
      .padding(.top, Tokens.spacingSm)

      Spacer()

      VStack(spacing: -Tokens.spacingCompact) {
        ZStack {
          if let highlight = summary.latestHighlight {
            SpeechBubble(
              message: highlight.message,
              ctaLabel: highlight.ctaLabel
            ) {
              if let consumed = viewModel.consumeHighlight() {
                onHighlightTap(consumed)
              }
            }
            .padding(.horizontal, Tokens.spacingMl)
          } else {
            SpeechBubble(message: " ", ctaLabel: " ") {}
              .padding(.horizontal, Tokens.spacingMl)
              .hidden()
              .allowsHitTesting(false)
              .accessibilityHidden(true)
          }
        }
        .zIndex(1)

        CharacterAvatarView(
          assetKey: summary.myCharacterAssetKey,
          size: 312,
          isPrimary: true
        )
      }

      Spacer()
    }
  }

  private var recordSheet: some View {
    VStack(spacing: 0) {
      Spacer(minLength: 0)
      RecordSheet(
        question: sheetQuestion,
        items: HomeRecordAction.allCases.map(\.sheetItem),
        onQuestionAction: {
          let action = withAnimation(.spring(duration: 0.2)) {
            viewModel.selectQuestionAction()
          }
          if let action {
            onQuestionAction(action)
          }
        },
        onSelectItem: { item in
          guard let action = HomeRecordAction(rawValue: item.id) else { return }
          let selected = withAnimation(.spring(duration: 0.2)) {
            viewModel.selectRecordAction(action)
          }
          if selected {
            onRecordAction(action)
          }
        }
      )
      .offset(y: sheetDragOffset)
      .gesture(
        DragGesture()
          .onChanged { value in
            sheetDragOffset = max(0, value.translation.height)
          }
          .onEnded { value in
            // 시트를 충분히 끌었거나 빠르게 내렸으면 닫는다.
            if value.translation.height > 80 || value.predictedEndTranslation.height > 200 {
              closeSheet(.drag)
            } else {
              withAnimation(.spring(duration: 0.2)) { sheetDragOffset = 0 }
            }
          }
      )
    }
    .ignoresSafeArea(edges: .bottom)
  }

  private var sheetQuestion: RecordSheetQuestionState {
    switch viewModel.questionCard {
    case .loading: .loading
    case .hidden: .hidden
    case .loaded(let question): .loaded(question.card(partnerName: viewModel.partnerName))
    }
  }

  private func closeSheet(_ method: HomeRecordMenuCloseMethod) {
    withAnimation(.spring(duration: 0.2)) {
      viewModel.closeRecordMenu(method: method)
    }
  }

  private var failedView: some View {
    VStack(spacing: Tokens.spacingLg) {
      Text("홈 정보를 불러오지 못했어요")
        .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
        .foregroundStyle(Tokens.colorTextPrimary)
      Text("네트워크 연결을 확인한 뒤 다시 시도해 주세요.")
        .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeSubhead))
        .foregroundStyle(Tokens.colorTextSecondary)
        .multilineTextAlignment(.center)
      CoupleButton("다시 확인") {
        Task { await viewModel.load() }
      }
      .frame(maxWidth: 220)
    }
    .padding(Tokens.spacingLg)
  }
}

extension HomeRecordAction {
  var sheetItem: RecordSheetItem {
    switch self {
    case .photo:
      RecordSheetItem(
        id: rawValue, title: title, iconName: "ic_record_camera",
        fallbackSystemName: "camera.fill", iconSize: 32, accessibilityLabel: accessibilityTitle)
    case .doodle:
      RecordSheetItem(
        id: rawValue, title: title, iconName: "ic_record_doodle",
        fallbackSystemName: "scribble.variable", iconSize: 28,
        accessibilityLabel: accessibilityTitle)
    case .text:
      RecordSheetItem(
        id: rawValue, title: title, iconName: "ic_record_write",
        fallbackSystemName: "doc.text.fill", iconSize: 24, accessibilityLabel: accessibilityTitle)
    case .voice:
      RecordSheetItem(
        id: rawValue, title: title, iconName: "ic_record_voice",
        fallbackSystemName: "mic.fill", iconSize: 28, accessibilityLabel: accessibilityTitle)
    }
  }
}
