# EmotionCallOverlay

홈 좌상단 상대 캐릭터 카드를 눌러 여는 전체 화면 감정 통화 오버레이. 보내기 전(`send`), 보낸 직후(`sent`), 받은 마음 확인·답장(`receivedCall`) 3가지 상태를 보여 준다.

| 플랫폼  | 구현                                                                                                                                                                                                                                                                                                                                |
| ------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| iOS     | `EmotionCallOverlay(partnerName:partnerAssetKey:elapsedText:subtitle:bubbleText:options:selectedId:highlightedId:isSending:onSelectOption:onClose:)` — [EmotionCallOverlay.swift](../../../apps/ios/CoupleKit/Sources/DesignSystem/Components/EmotionCallOverlay.swift)                                                             |
| Android | `EmotionCallOverlay(partnerName, partnerAssetKey, elapsedText, subtitle, bubbleText, options, selectedId, highlightedId, isSending, onSelectOption, onClose, modifier)` — [EmotionCallOverlay.kt](../../../apps/android/core/designsystem/src/main/kotlin/com/meonjaldan/couple/core/designsystem/components/EmotionCallOverlay.kt) |

시안: Figma `콩닥` `445:4619`(`emotion/send`), `445:4719`(`emotion/sent`), `445:4991`(`emotion/received_call`).

## 속성

| 속성            | 값                                                                              |
| --------------- | ------------------------------------------------------------------------------- |
| partnerName     | 상대 이름 (`<상대>♥` 1줄 말줄임)                                                |
| partnerAssetKey | 상대 캐릭터 에셋 키                                                             |
| elapsedText     | 상단 경과 시간 텍스트 (`00 : 00` 형식, 연 시점부터 1초씩 증가)                  |
| subtitle        | 상단 안내 문구 (예: `수지에게 마음을 보내보세요`, `수지에게 마음이 전해졌어요`) |
| bubbleText      | 캐릭터 위 말풍선 문구 (없으면 표시하지 않음)                                    |
| options         | 감정 버튼 4종 (`id`, `label`, `iconName`/`iconRes`, `accessibilityLabel`)       |
| selectedId      | 방금 보낸 감정 ID (초록 배경·초록 테두리 강조)                                  |
| highlightedId   | 상대가 보낸 감정 ID (`receivedCall`에서 기본 강조)                              |
| isSending       | 전송 중 여부 (중복 탭 차단)                                                     |
| onSelectOption  | 감정 버튼 탭                                                                    |
| onClose         | 하단 `X 닫기` 버튼 탭                                                           |

## 토큰과 치수

- 배경: `color.bg.call-overlay` (`rgba(25, 26, 31, 0.94)`)
- 상단 타이틀: MemomentKkukkukk `font-size.title`, `color.text.inverse`, 1줄 말줄임
- 경과 시간: `color.status.success` 초록 점 + Pretendard Medium `font-size.label`, `color.text.inverse`
- 안내 문구: Pretendard Regular `font-size.subhead`, `color.text.inverse`
- 감정 버튼(4칸 균등): 원형 `64` 배경(`color.bg.call-button`, 선택 시 `color.bg.call-button-selected` + `color.border.success` 테두리, `highlightedId`는 `color.border.brand` 테두리), 이모지 `32`, 라벨 Pretendard Medium `font-size.caption` `color.text.inverse`(선택 시 `color.status.success`)
- 하단 닫기 버튼: `56` 원형 `color.status.danger`, `ic_close` `24`

## 접근성

- 감정 버튼마다 `accessibilityLabel`(`<감정> 보내기`)을 붙인다.
- 하단 닫기 버튼에 `감정 통화 닫기` 라벨을 붙인다.
