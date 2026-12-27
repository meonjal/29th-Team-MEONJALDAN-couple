# SpeechBubble

상대방의 최신 소식(새 일기 / 받은 마음)을 캐릭터 위에 표시하는 생각 말풍선 + 바로가기 CTA 컴포넌트.

## 인터페이스

- **iOS**: `SpeechBubble(message: String, ctaLabel: String? = nil, onCtaTap: (() -> Void)? = nil)`
- **Android**: `SpeechBubble(message: String, ctaLabel: String? = null, onCtaTap: (() -> Unit)? = null, modifier: Modifier = Modifier, ctaEnabled: Boolean = true)`

`ctaLabel`이 `nil`/`null`이면 CTA 버튼을 그리지 않고 본문만 표시한다(`home/emotion_replied` 등).

## 디자인 토큰 및 레이아웃 (Figma `403:1442` / `403:1443`)

- **본체 (body)**: `colorBgSurface`, `radiusFull` 알약형, 최소 높이 `34`, 사방 패딩 `spacingXs` (4), 본문-CTA 간격 `spacingSm` (8), 그림자 `colorShadowBubble` (`0 4 6`, SwiftUI `radius: 3, y: 4`)
- **본문**: `Gaegu Bold` `fontSizeBody` (16), `colorTextBubble`, 왼쪽 추가 패딩 `spacingSm` (8), 1줄 말줄임(`Ellipsis`)
- **CTA 버튼**: `colorBgInverse` 배경 + `1px` `colorBgInverse` 손그림 외곽선(`WobblyRoundedRectangle` / `WobblyRoundedRectShape`, `radiusFull`, `amplitude: 0.65`, `wavelength: 5.5`), 최소 크기 `45×26`, 패딩 `spacingCompact` (12) × `spacingXs` (4), `MemomentKkukkukk` `fontSizeLabel` (13), `colorTextInverse`, intrinsic width (줄바꿈 금지)
- **꼬리 (tail)**: 본체 좌측 기준 `spacingMl` (20) 오프셋, 상단 간격 `spacingXs` (4), `colorBgSurface` 원 2개(`8×8`, `5×5`)를 `spacingXs` (4) 간격으로 하단 정렬 배치
