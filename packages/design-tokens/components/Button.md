# Button

| 플랫폼  | 구현                                                                                                                                                                                             |
| ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| iOS     | `CoupleButton(_ title:variant:action:)` — [CoupleButton.swift](../../../apps/ios/CoupleKit/Sources/DesignSystem/Components/CoupleButton.swift)                                                   |
| Android | `CoupleButton(text, onClick, modifier, variant)` — [CoupleButton.kt](../../../apps/android/core/designsystem/src/main/kotlin/com/meonjaldan/couple/core/designsystem/components/CoupleButton.kt) |

## 속성

| 속성    | 값                     | 기본값    |
| ------- | ---------------------- | --------- |
| variant | `primary`, `secondary` | `primary` |
| 너비    | 부모 너비를 채운다     | —         |

## 토큰

| 부분           | primary                    | secondary             |
| -------------- | -------------------------- | --------------------- |
| 배경           | `color.brand.default`      | `color.brand.subtle`  |
| 글자           | `color.gray.0`             | `color.brand.default` |
| 글자 크기·굵기 | `font-size.body`, SemiBold | 같음                  |
| 세로 여백      | `spacing.md`               | 같음                  |
| 모서리         | `radius.md`                | 같음                  |

## 아직 없는 것

비활성(disabled), 로딩 상태, 크기(size) 속성. 추가할 때 이 명세를 먼저 고친다.
