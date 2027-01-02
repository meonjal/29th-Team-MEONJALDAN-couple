import SwiftUI

/// 명세: packages/design-tokens/components/TopNavBar.md
public struct TopNavBar: View {
  private let partnerAssetKey: String?
  private let title: String
  private let unreadNotificationCount: Int
  private let onNotificationTap: () -> Void
  private let onPartnerTap: () -> Void
  private let onMenuTap: () -> Void

  public init(
    title: String = "콩닥",
    partnerAssetKey: String? = nil,
    unreadNotificationCount: Int = 0,
    onPartnerTap: @escaping () -> Void = {},
    onNotificationTap: @escaping () -> Void,
    onMenuTap: @escaping () -> Void
  ) {
    self.title = title
    self.onPartnerTap = onPartnerTap
    self.partnerAssetKey = partnerAssetKey
    self.unreadNotificationCount = unreadNotificationCount
    self.onNotificationTap = onNotificationTap
    self.onMenuTap = onMenuTap
  }

  public var body: some View {
    HStack(alignment: .center) {
      if let partnerAssetKey {
        Button(action: onPartnerTap) {
          HStack(spacing: Tokens.spacingSm) {
            CoupleRemoteImage(assetKey: partnerAssetKey) { image in
              image.resizable().scaledToFit()
            } placeholder: {
              logoView
            }
            .frame(width: 52, height: 44)
            Image(systemName: "heart.fill")
              .foregroundStyle(Tokens.colorStatusDanger)
              .padding(.horizontal, Tokens.spacingMd)
              .padding(.vertical, Tokens.spacingSm)
              .background(Tokens.colorBgSurface, in: Capsule())
          }
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("상대방과 마음 주고받기")
      } else {
        logoView.accessibilityLabel(title)
      }

      Spacer()

      HStack(spacing: Tokens.spacingMd) {
        Button(action: onNotificationTap) {
          ZStack(alignment: .bottomTrailing) {
            CoupleTemplateIcon(assetName: "ic_paw_alarm", fallbackSystemName: "pawprint.fill")
              .foregroundStyle(Tokens.colorIconDisabled)
              .frame(width: 24, height: 24)

            if unreadNotificationCount > 0 {
              Circle()
                .fill(Tokens.colorBadgeUnread)
                .frame(width: 6, height: 6)
                .offset(x: 1, y: 1)
            }
          }
          .frame(width: 44, height: 44)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
          unreadNotificationCount > 0 ? "알림, 미읽음 \(unreadNotificationCount)건" : "알림")

        Button(action: onMenuTap) {
          CoupleTemplateIcon(assetName: "ic_settings", fallbackSystemName: "gearshape.fill")
            .foregroundStyle(Tokens.colorIconDisabled)
            .frame(width: 22, height: 22)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("설정")
      }
    }
    .padding(.horizontal, Tokens.spacingMl)
    .padding(.vertical, Tokens.spacingCompact)
  }

  @ViewBuilder
  private var logoView: some View {
    if let bundledLogo = CoupleBundledImage.load(named: "ic_logo") {
      bundledLogo
        .resizable()
        .scaledToFit()
        .frame(width: 40, height: 40)
    } else {
      Image(systemName: "house.fill")
        .font(.system(size: Tokens.fontSizeTitle, weight: .bold))
        .foregroundStyle(Tokens.colorIconPrimary)
        .frame(width: 40, height: 40)
    }
  }
}
