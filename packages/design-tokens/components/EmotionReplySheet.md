# EmotionReplySheet

홈 말풍선의 `나도 보내기` 버튼을 눌렀을 때 여는 감정 답장 바텀시트. 열고 닫는 상태, 딤, 아래로 끌어서 닫기는 화면(`HomeFeature`)이 맡고, 이 컴포넌트는 시트 본문만 그린다.

| 플랫폼  | 구현                                                                                                                                                                                                                                              |
| ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| iOS     | `EmotionReplySheet(title:options:highlightedId:isSending:onSelectOption:)` — [EmotionReplySheet.swift](../../../apps/ios/CoupleKit/Sources/DesignSystem/Components/EmotionReplySheet.swift)                                                       |
| Android | `EmotionReplySheet(title, options, highlightedId, isSending, onSelectOption, modifier)` — [EmotionReplySheet.kt](../../../apps/android/core/designsystem/src/main/kotlin/com/meonjaldan/couple/core/designsystem/components/EmotionReplySheet.kt) |

시안: Figma `콩닥` `441:3697`(`home/emotion_reply_sheet` 기본), `445:5114`(`home/emotion_reply_sheet` 선택/강조).

## 속성

| 속성           | 값                                                                        |
| -------------- | ------------------------------------------------------------------------- |
| title          | 시트 상단 문구 (예: `수지에게 나도 마음 보내기`)                          |
| options        | 감정 항목 4종 (`id`, `label`, `iconName`/`iconRes`, `accessibilityLabel`) |
| highlightedId  | 상대가 보낸 감정 ID (파란 테두리 `color.border.brand` 기본 강조)          |
| isSending      | 전송 중 여부 (중복 탭 차단)                                               |
| onSelectOption | 감정 항목 탭                                                              |

## 토큰과 치수

- 시트: `color.bg.surface`, 위쪽 모서리 `radius.xxl`, 여백 위 `spacing.compact`·좌우 `spacing.md`·아래 `spacing.xxl`
- 핸들: `36×4`, `color.bg.muted`, `radius.full`
- 제목: MemomentKkukkukk `font-size.heading`, `color.text.title`, 1줄 말줄임
- 감정 버튼(4칸 균등): 원형 `64` `color.bg.page` (강조 항목은 `2` 두께 `color.border.brand` 테두리), 이모지 `32`, 이름 Pretendard Medium `font-size.label` `color.text.primary` (강조 시 `color.text.brand`)
- 딤(화면): `color.bg.dim`

## 접근성

- 감정 버튼마다 `accessibilityLabel`(`<감정> 보내기`)을 붙인다.
