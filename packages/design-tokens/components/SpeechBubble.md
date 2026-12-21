# SpeechBubble

| 플랫폼  | 구현                                                                                                                                                                                                  |
| ------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| iOS     | `SpeechBubble(message:ctaLabel:onCtaTap:)` — [SpeechBubble.swift](../../../apps/ios/CoupleKit/Sources/DesignSystem/Components/SpeechBubble.swift)                                                     |
| Android | `SpeechBubble(message, ctaLabel, onCtaTap, modifier)` — [SpeechBubble.kt](../../../apps/android/core/designsystem/src/main/kotlin/com/meonjaldan/couple/core/designsystem/components/SpeechBubble.kt) |

## 속성

| 속성     | 타입         | 기본값 | 설명                                               |
| -------- | ------------ | ------ | -------------------------------------------------- |
| message  | `String`     | —      | 상대의 최신 소식 안내 문구                         |
| ctaLabel | `String`     | —      | 바로가기 버튼 라벨 (예: `"읽기"`, `"나도 보내기"`) |
| onCtaTap | `() -> Void` | —      | 바로가기 버튼 클릭 콜백 (진입 시 읽음 처리)        |

## 레이아웃

- 둥근 사각형 말풍선 본체 + 하단 중앙 생각 말풍선 꼬리(원 2개: `8×8`, `5×5`)
- 본체 내부: `Gaegu Bold` 메시지 텍스트와 우측 CTA 캡슐 버튼
- CTA 버튼은 고정폭 대신 `paddingHorizontal: spacing.compact`, `paddingVertical: spacing.xs` 기반 intrinsic width를 사용해 다이나믹 타입에서도 줄바꿈·잘림을 방지한다.

## 토큰

| 부분            | 토큰 / 스타일                                                         |
| --------------- | --------------------------------------------------------------------- |
| 말풍선 배경     | `color.bg.surface`, 모서리 `radius.xl`                                |
| 말풍선 꼬리     | 생각 말풍선 원 2개 (`8×8`, `5×5`), `color.bg.surface`                 |
| 말풍선 그림자   | `color.shadow.bubble` (offset y: 4, blur: 6)                          |
| 메시지 텍스트   | `Gaegu Bold`, `color.text.bubble`, `font-size.subhead`                |
| CTA 배경/테두리 | `color.bg.inverse`, `1px color.gray.900` 테두리, 모서리 `radius.full` |
| CTA 텍스트      | `color.text.inverse`, `font-size.caption`, Medium                     |
| CTA 여백        | 가로 `spacing.compact`, 세로 `spacing.xs`                             |
| 내부 패딩       | 가로 `spacing.md`, 세로 `spacing.compact`                             |
