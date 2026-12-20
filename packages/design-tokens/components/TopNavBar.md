# TopNavBar

| 플랫폼  | 구현                                                                                                                                                                                                                          |
| ------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| iOS     | `TopNavBar(title:unreadNotificationCount:onNotificationTap:onMenuTap:)` — [TopNavBar.swift](../../../apps/ios/CoupleKit/Sources/DesignSystem/Components/TopNavBar.swift)                                                      |
| Android | `TopNavBar(onNotificationTap, onMenuTap, modifier, title, unreadNotificationCount)` — [TopNavBar.kt](../../../apps/android/core/designsystem/src/main/kotlin/com/meonjaldan/couple/core/designsystem/components/TopNavBar.kt) |

## 속성

| 속성                    | 타입         | 기본값   | 설명                                                      |
| ----------------------- | ------------ | -------- | --------------------------------------------------------- |
| title                   | `String`     | `"콩닥"` | 좌측 로고/서비스명 텍스트                                 |
| unreadNotificationCount | `Int`        | `0`      | 0보다 크면 알림 아이콘 우상단에 미읽음 배지(빨간 점) 노출 |
| onNotificationTap       | `() -> Void` | —        | 알림 아이콘 클릭 콜백                                     |
| onMenuTap               | `() -> Void` | —        | 더보기(메뉴) 아이콘 클릭 콜백                             |

## 레이아웃

- 좌측: 로고 텍스트(`title`)
- 우측: 알림(종) 아이콘 버튼 + 더보기(메뉴) 아이콘 버튼
- 가로 여백: `spacing.ml`, 세로 여백: `spacing.compact`

## 토큰

| 부분        | 토큰 / 스타일                              |
| ----------- | ------------------------------------------ |
| 배경        | 투명 (상위 `color.bg.page` 위 배치)        |
| 로고 텍스트 | `color.text.title`, `font-size.title`      |
| 아이콘      | `color.icon.primary`                       |
| 미읽음 배지 | `color.badge.unread`, 원형 (`radius.full`) |
| 아이콘 간격 | `spacing.md`                               |
