import DesignSystem
import SwiftUI

#if canImport(UIKit)
  import UIKit
#endif

public struct HomeView: View {
  @State private var viewModel: HomeViewModel
  private let onNotificationTap: () -> Void
  private let onMenuTap: () -> Void
  private let onSelectTab: (BottomNavTab) -> Void
  private let onFabTap: () -> Void
  private let onHighlightTap: (HomeHighlight) -> Void
  private let onRecordAction: (HomeRecordAction) -> Void

  public init(
    viewModel: HomeViewModel = HomeViewModel(),
    onNotificationTap: @escaping () -> Void = {},
    onMenuTap: @escaping () -> Void = {},
    onSelectTab: @escaping (BottomNavTab) -> Void = { _ in },
    onFabTap: @escaping () -> Void = {},
    onHighlightTap: @escaping (HomeHighlight) -> Void = { _ in },
    onRecordAction: @escaping (HomeRecordAction) -> Void = { _ in }
  ) {
    _viewModel = State(initialValue: viewModel)
    self.onNotificationTap = onNotificationTap
    self.onMenuTap = onMenuTap
    self.onSelectTab = onSelectTab
    self.onFabTap = onFabTap
    self.onHighlightTap = onHighlightTap
    self.onRecordAction = onRecordAction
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
            withAnimation(.spring(duration: 0.22)) {
              viewModel.tapFab()
            }
            onFabTap()
          }
        )
      }
      .background(Tokens.colorBgPage.ignoresSafeArea())

      if viewModel.isRecordMenuExpanded {
        recordSpeedDialOverlay
          .transition(.opacity)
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

  private var recordSpeedDialOverlay: some View {
    ZStack(alignment: .bottomTrailing) {
      Tokens.colorBgDim
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture {
          withAnimation(.spring(duration: 0.2)) {
            viewModel.closeRecordMenu(method: .dim)
          }
        }
        .accessibilityLabel("기록 메뉴 닫기")
        .accessibilityAddTraits(.isButton)

      VStack(spacing: Tokens.spacingCompact) {
        VStack(spacing: Tokens.spacingSm) {
          ForEach(HomeRecordAction.allCases, id: \.self) { action in
            Button {
              withAnimation(.spring(duration: 0.2)) {
                viewModel.selectRecordAction(action)
              }
              onRecordAction(action)
            } label: {
              recordActionIcon(for: action)
                .foregroundStyle(Tokens.colorIconPrimary)
                .frame(width: 60, height: 60)
                .background(Tokens.colorBgSubtle)
                .clipShape(Circle())
                .shadow(color: Tokens.colorShadowFab, radius: 3, x: 0, y: 0)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(action.accessibilityTitle)
          }
        }

        Button {
          withAnimation(.spring(duration: 0.2)) {
            viewModel.closeRecordMenu(method: .chevron)
          }
        } label: {
          speedDialIcon(
            assetName: "ic_chevron_down",
            fallbackSystemName: "chevron.down",
            width: 24,
            height: 24
          )
          .foregroundStyle(Tokens.colorIconInverse)
          .frame(width: 60, height: 60)
          .background(Tokens.colorBgInverse)
          .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("기록 메뉴 닫기")
      }
      .padding(.trailing, Tokens.spacingMl)
      .padding(.bottom, Tokens.spacingMd)
    }
  }

  @ViewBuilder
  private func recordActionIcon(for action: HomeRecordAction) -> some View {
    switch action {
    case .question:
      speedDialIcon(
        assetName: "ic_record_question",
        fallbackSystemName: "questionmark.bubble.fill",
        width: 30,
        height: 27
      )
    case .write:
      speedDialIcon(
        assetName: "ic_record_write",
        fallbackSystemName: "doc.text.fill",
        width: 28,
        height: 28
      )
    case .doodle:
      speedDialIcon(
        assetName: "ic_record_doodle",
        fallbackSystemName: "scribble.variable",
        width: 28,
        height: 28
      )
    case .camera:
      speedDialIcon(
        assetName: "ic_record_camera",
        fallbackSystemName: "camera.fill",
        width: 32,
        height: 32
      )
    }
  }

  @ViewBuilder
  private func speedDialIcon(
    assetName: String,
    fallbackSystemName: String,
    width: CGFloat,
    height: CGFloat
  ) -> some View {
    #if canImport(UIKit)
      if let uiImage = UIImage(named: assetName, in: .main, compatibleWith: nil) {
        Image(uiImage: uiImage)
          .renderingMode(.template)
          .resizable()
          .scaledToFit()
          .frame(width: width, height: height)
      } else {
        Image(systemName: fallbackSystemName)
          .resizable()
          .scaledToFit()
          .frame(width: width, height: height)
      }
    #else
      Image(systemName: fallbackSystemName)
        .resizable()
        .scaledToFit()
        .frame(width: width, height: height)
    #endif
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
