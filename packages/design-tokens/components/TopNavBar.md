# TopNavBar

| 플랫폼  | 구현                                                                                                                                                                                                                          |
| ------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| iOS     | `TopNavBar(title:unreadNotificationCount:onNotificationTap:onMenuTap:)` — [TopNavBar.swift](../../../apps/ios/CoupleKit/Sources/DesignSystem/Components/TopNavBar.swift)                                                      |
| Android | `TopNavBar(onNotificationTap, onMenuTap, modifier, title, unreadNotificationCount)` — [TopNavBar.kt](../../../apps/android/core/designsystem/src/main/kotlin/com/meonjaldan/couple/core/designsystem/components/TopNavBar.kt) |

## 속성

| 속성                    | 타입         | 기본값   | 설명                                                      |
| ----------------------- | ------------ | -------- | --------------------------------------------------------- |
| title                   | `String`     | `"콩닥"` | 좌측 로고 심볼의 접근성 라벨                              |
| unreadNotificationCount | `Int`        | `0`      | 0보다 크면 알림 아이콘 우하단에 미읽음 배지(빨간 점) 노출 |
| onNotificationTap       | `() -> Void` | —        | 발바닥 알림 아이콘 클릭 콜백                              |
| onMenuTap               | `() -> Void` | —        | 설정(톱니바퀴) 아이콘 클릭 콜백                           |

## 레이아웃

- 좌측: 집+고양이 로고 심볼 (`ic_logo`, `40×40`)
- 우측: 발바닥 알림 아이콘 (`ic_paw_alarm`, `24×24`, 우하단 `6×6` 미읽음 배지) + 설정(톱니바퀴) 아이콘 (`ic_settings`, `22×22`)
- 가로 여백: `spacing.ml`, 세로 여백: `spacing.compact`

## 토큰

| 부분        | 토큰 / 스타일                              |
| ----------- | ------------------------------------------ |
| 배경        | 투명 (상위 `color.bg.page` 위 배치)        |
| 로고 심볼   | `ic_logo` (`40×40`, 원본 컬러)             |
| 아이콘      | `color.icon.primary`                       |
| 미읽음 배지 | `color.badge.unread`, 원형 (`radius.full`) |
| 아이콘 간격 | `spacing.md`                               |
