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

- 하단 배경: `color.bg.nav-fade` 0% → 100% 세로 그라데이션. 시스템 내비게이션 영역에는 화면 배경(`color.bg.page`)이 보인다
- 바깥 여백: 좌우 `spacing.compact`, 위아래 `spacing.sm`
- 좌측~중앙: `color.bg.muted` 알약 컨테이너(`radius.full`, 내부 패딩 `spacing.xs`) 안에 `홈`(`ic_home`) · `기록`(`ic_journal`) 2개 탭을 간격 없이 배치, 선택된 탭만 흰 알약(`color.bg.surface`, `radius.full`)으로 강조
- 탭: 최소 높이 `52`, 좌우 패딩 `spacing.xl`, 아이콘 `24×24`, 아이콘과 라벨 간격 `spacing.xs`
- 우측: 검정 원형 기록 추가 버튼(FAB, `60×60`, `radius.full`, 흰색 펜 `ic_draw` 아이콘)

## 토큰

| 부분                  | 토큰 / 스타일                                                  |
| --------------------- | -------------------------------------------------------------- |
| 하단 그라데이션       | `color.bg.nav-fade` (alpha 0 → 1.0)                            |
| 탭 컨테이너 배경      | `color.bg.muted`, 모서리 `radius.full`, 내부 패딩 `spacing.xs` |
| 선택 탭 알약 배경     | `color.bg.surface`, 모서리 `radius.full` (플랫, 그림자 없음)   |
| 활성 탭 아이콘/글자   | `color.icon.primary` / `color.text.primary`                    |
| 비활성 탭 아이콘/글자 | `color.icon.secondary` / `color.text.secondary`                |
| 탭 라벨 크기          | `font-size.xs`, 줄 높이 `14`, 자간 `-2%`                       |
| FAB 크기 / 배경       | `60×60`, `color.bg.inverse`, `radius.full`                     |
| FAB 아이콘            | `ic_draw` (`24×24`), `color.icon.inverse`                      |
