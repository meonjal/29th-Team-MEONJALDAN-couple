import SwiftUI

/// 명세: packages/design-tokens/components/TopNavBar.md
public struct TopNavBar: View {
  private let title: String
  private let unreadNotificationCount: Int
  private let onNotificationTap: () -> Void
  private let onMenuTap: () -> Void

  public init(
    title: String = "콩닥",
    unreadNotificationCount: Int = 0,
    onNotificationTap: @escaping () -> Void,
    onMenuTap: @escaping () -> Void
  ) {
    self.title = title
    self.unreadNotificationCount = unreadNotificationCount
    self.onNotificationTap = onNotificationTap
    self.onMenuTap = onMenuTap
  }

  public var body: some View {
    HStack(alignment: .center) {
      Text(title)
        .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeTitle))
        .foregroundStyle(Tokens.colorTextTitle)

      Spacer()

      HStack(spacing: Tokens.spacingMd) {
        Button(action: onNotificationTap) {
          ZStack(alignment: .topTrailing) {
            Image(systemName: "bell")
              .font(.system(size: Tokens.fontSizeSubtitle, weight: .medium))
              .foregroundStyle(Tokens.colorIconPrimary)
              .frame(width: Tokens.spacingLg, height: Tokens.spacingLg)

            if unreadNotificationCount > 0 {
              Circle()
                .fill(Tokens.colorBadgeUnread)
                .frame(width: Tokens.spacingSm, height: Tokens.spacingSm)
                .offset(x: Tokens.spacingXxs, y: -Tokens.spacingXxs)
            }
          }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
          unreadNotificationCount > 0 ? "알림, 미읽음 \(unreadNotificationCount)건" : "알림")

        Button(action: onMenuTap) {
          Image(systemName: "line.3.horizontal")
            .font(.system(size: Tokens.fontSizeSubtitle, weight: .medium))
            .foregroundStyle(Tokens.colorIconPrimary)
            .frame(width: Tokens.spacingLg, height: Tokens.spacingLg)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("더보기")
      }
    }
    .padding(.horizontal, Tokens.spacingMl)
    .padding(.vertical, Tokens.spacingCompact)
  }
}
