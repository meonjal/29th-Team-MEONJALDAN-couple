import DesignSystem
import SwiftUI

public struct HomeView: View {
  @State private var viewModel: HomeViewModel
  private let onNotificationTap: () -> Void
  private let onMenuTap: () -> Void
  private let onSelectTab: (BottomNavTab) -> Void
  private let onFabTap: () -> Void
  private let onHighlightTap: (HomeHighlight) -> Void

  public init(
    viewModel: HomeViewModel = HomeViewModel(),
    onNotificationTap: @escaping () -> Void = {},
    onMenuTap: @escaping () -> Void = {},
    onSelectTab: @escaping (BottomNavTab) -> Void = { _ in },
    onFabTap: @escaping () -> Void = {},
    onHighlightTap: @escaping (HomeHighlight) -> Void = { _ in }
  ) {
    _viewModel = State(initialValue: viewModel)
    self.onNotificationTap = onNotificationTap
    self.onMenuTap = onMenuTap
    self.onSelectTab = onSelectTab
    self.onFabTap = onFabTap
    self.onHighlightTap = onHighlightTap
  }

  public var body: some View {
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
          viewModel.tapFab()
          onFabTap()
        }
      )
    }
    .background(Tokens.colorBgPage.ignoresSafeArea())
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
          Text("함께한 지 D+\(summary.daysTogether)")
            .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeTitle))
            .foregroundStyle(Tokens.colorTextTitle)
        }
      }
      .padding(.horizontal, Tokens.spacingMl)
      .padding(.top, Tokens.spacingSm)

      Spacer()

      VStack(spacing: -12) {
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
