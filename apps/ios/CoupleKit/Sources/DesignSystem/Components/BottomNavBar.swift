import SwiftUI

/// 명세: packages/design-tokens/components/BottomNavBar.md
public enum BottomNavTab: String, Equatable, Sendable, CaseIterable {
  case home
  case record

  public var title: String {
    switch self {
    case .home: "홈"
    case .record: "기록"
    }
  }

  fileprivate func systemImageName(isSelected: Bool) -> String {
    switch self {
    case .home: isSelected ? "house.fill" : "house"
    case .record: isSelected ? "book.closed.fill" : "book.closed"
    }
  }
}

/// 명세: packages/design-tokens/components/BottomNavBar.md
public struct BottomNavBar: View {
  private let selectedTab: BottomNavTab
  private let onSelectTab: (BottomNavTab) -> Void
  private let onFabTap: () -> Void

  public init(
    selectedTab: BottomNavTab = .home,
    onSelectTab: @escaping (BottomNavTab) -> Void,
    onFabTap: @escaping () -> Void
  ) {
    self.selectedTab = selectedTab
    self.onSelectTab = onSelectTab
    self.onFabTap = onFabTap
  }

  public var body: some View {
    HStack(spacing: Tokens.spacingCompact) {
      HStack(spacing: Tokens.spacingXl) {
        ForEach(BottomNavTab.allCases, id: \.self) { tab in
          let isSelected = tab == selectedTab
          Button {
            onSelectTab(tab)
          } label: {
            VStack(spacing: Tokens.spacingXs) {
              Image(systemName: tab.systemImageName(isSelected: isSelected))
                .font(.system(size: Tokens.fontSizeSubtitle, weight: .medium))
                .foregroundStyle(isSelected ? Tokens.colorIconPrimary : Tokens.colorIconSecondary)
              Text(tab.title)
                .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeXs))
                .foregroundStyle(isSelected ? Tokens.colorTextPrimary : Tokens.colorTextSecondary)
            }
            .frame(minWidth: Tokens.spacingXl)
          }
          .buttonStyle(.plain)
          .accessibilityLabel(tab.title)
        }
      }
      .padding(.horizontal, Tokens.spacingXl)
      .padding(.vertical, Tokens.spacingCompact)
      .background(Tokens.colorBgSurface)
      .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusFull))
      .shadow(color: Tokens.colorShadowBubble, radius: 6, x: 0, y: 4)

      Spacer(minLength: Tokens.spacingSm)

      Button(action: onFabTap) {
        Image(systemName: "plus")
          .font(.system(size: Tokens.fontSizeTitle, weight: .semibold))
          .foregroundStyle(Tokens.colorIconInverse)
          .frame(width: 56, height: 56)
          .background(Tokens.colorBgInverse)
          .clipShape(Circle())
          .shadow(color: Tokens.colorShadowBubble, radius: 6, x: 0, y: 4)
      }
      .buttonStyle(.plain)
      .accessibilityLabel("기록 추가")
    }
    .padding(.horizontal, Tokens.spacingMl)
    .padding(.top, Tokens.spacingCompact)
    .padding(.bottom, Tokens.spacingMd)
    .background(
      LinearGradient(
        colors: [
          Tokens.colorBgNavFade.opacity(0.66),
          Tokens.colorBgNavFade,
        ],
        startPoint: .top,
        endPoint: .bottom
      )
      .ignoresSafeArea(edges: .bottom)
    )
  }
}
