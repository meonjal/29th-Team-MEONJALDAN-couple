import SwiftUI

#if canImport(UIKit)
  import UIKit
#endif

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

  fileprivate var assetName: String {
    switch self {
    case .home: "ic_home"
    case .record: "ic_journal"
    }
  }

  fileprivate func fallbackSystemImageName(isSelected: Bool) -> String {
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
      HStack(spacing: Tokens.spacingXs) {
        ForEach(BottomNavTab.allCases, id: \.self) { tab in
          let isSelected = tab == selectedTab
          Button {
            onSelectTab(tab)
          } label: {
            VStack(spacing: Tokens.spacingXs) {
              iconView(
                assetName: tab.assetName,
                fallbackSystemName: tab.fallbackSystemImageName(isSelected: isSelected)
              )
              .foregroundStyle(isSelected ? Tokens.colorIconPrimary : Tokens.colorIconSecondary)
              .frame(width: 22, height: 22)

              Text(tab.title)
                .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeXs))
                .foregroundStyle(isSelected ? Tokens.colorTextPrimary : Tokens.colorTextSecondary)
            }
            .frame(minWidth: Tokens.spacingXl)
            .padding(.horizontal, Tokens.spacingLg)
            .padding(.vertical, Tokens.spacingSm)
            .background(isSelected ? Tokens.colorBgSurface : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusFull))
            .shadow(
              color: isSelected ? Tokens.colorShadowBubble : Color.clear,
              radius: 4,
              x: 0,
              y: 2
            )
          }
          .buttonStyle(.plain)
          .accessibilityLabel(tab.title)
        }
      }
      .padding(Tokens.spacingXs)
      .background(Tokens.colorBgMuted)
      .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusFull))

      Spacer(minLength: Tokens.spacingSm)

      Button(action: onFabTap) {
        iconView(assetName: "ic_draw", fallbackSystemName: "pencil")
          .foregroundStyle(Tokens.colorIconInverse)
          .frame(width: 24, height: 24)
          .frame(width: 60, height: 60)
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

  @ViewBuilder
  private func iconView(assetName: String, fallbackSystemName: String) -> some View {
    if let bundled = loadBundledImage(named: assetName) {
      bundled
        .renderingMode(.template)
        .resizable()
        .scaledToFit()
    } else {
      Image(systemName: fallbackSystemName)
        .resizable()
        .scaledToFit()
    }
  }

  private func loadBundledImage(named name: String) -> Image? {
    #if canImport(UIKit)
      guard let image = UIImage(named: name, in: .main, compatibleWith: nil) else {
        return nil
      }
      return Image(uiImage: image)
    #else
      return nil
    #endif
  }
}
