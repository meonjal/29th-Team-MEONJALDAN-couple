# BottomNavBar

| 플랫폼  | 구현                                                                                                                                                                                                         |
| ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| iOS     | `BottomNavBar(selectedTab:onSelectTab:onFabTap:)` — [BottomNavBar.swift](../../../apps/ios/CoupleKit/Sources/DesignSystem/Components/BottomNavBar.swift)                                                     |
| Android | `BottomNavBar(selectedTab, onSelectTab, onFabTap, modifier)` — [BottomNavBar.kt](../../../apps/android/core/designsystem/src/main/kotlin/com/meonjaldan/couple/core/designsystem/components/BottomNavBar.kt) |

## 속성

| 속성        | 타입                | 기본값 | 설명                                            |
| ----------- | ------------------- | ------ | ----------------------------------------------- |
| selectedTab | `BottomNavTab`      | `home` | 현재 선택된 탭 (`home`: `홈`, `record`: `기록`) |
| onSelectTab | `(BottomNavTab) ->` | —      | 탭 선택 콜백                                    |
| onFabTap    | `() -> Void`        | —      | 우측 원형 기록 추가 버튼(FAB) 클릭 콜백         |

## 레이아웃

- 하단 배경: `color.bg.nav-fade` 66% → 100% 세로 그라데이션
- 좌측~중앙: `홈` · `기록` 2개 탭을 감싸는 캡슐형 바 (`radius.full`, 좌우 패딩 `spacing.xl`)
- 우측: 원형 기록 추가 버튼(FAB, `radius.full`, `+` 아이콘)

## 토큰

| 부분                  | 토큰 / 스타일                                                          |
| --------------------- | ---------------------------------------------------------------------- |
| 하단 그라데이션       | `color.bg.nav-fade` (alpha 0.66 → 1.0)                                 |
| 탭 바 배경            | `color.bg.surface`, 모서리 `radius.full`, 그림자 `color.shadow.bubble` |
| 활성 탭 아이콘/글자   | `color.icon.primary` / `color.text.primary`                            |
| 비활성 탭 아이콘/글자 | `color.icon.secondary` / `color.text.secondary`                        |
| 탭 라벨 크기          | `font-size.xs`                                                         |
| 탭 바 좌우 패딩       | `spacing.xl`                                                           |
| FAB 배경 / 아이콘     | `color.bg.inverse` / `color.icon.inverse`, `radius.full`               |
