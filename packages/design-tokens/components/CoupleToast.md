# CoupleToast

홈 화면 하단에 잠시 띄우는 알약형 토스트 메시지. 답장 완료(`수지에게 '보고싶어'를 보냈어요`)와 에러 알림(`마음을 보내지 못했어요. 다시 시도해 주세요.`)에 사용한다.

| 플랫폼  | 구현                                                                                                                                                                                  |
| ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| iOS     | `CoupleToast(message:style:)` — [CoupleToast.swift](../../../apps/ios/CoupleKit/Sources/DesignSystem/Components/CoupleToast.swift)                                                    |
| Android | `CoupleToast(message, style, modifier)` — [CoupleToast.kt](../../../apps/android/core/designsystem/src/main/kotlin/com/meonjaldan/couple/core/designsystem/components/CoupleToast.kt) |

시안: Figma `콩닥` `445:5182`(`home/emotion_replied`).

## 속성

| 속성    | 값                                               |
| ------- | ------------------------------------------------ |
| message | 표시할 문구 (1줄 말줄임)                         |
| style   | `success`(초록 체크 아이콘) · `error`(경고 표시) |

## 토큰과 치수

- 배경: `color.bg.toast`, 모서리 `radius.full`
- 패딩: 좌우 `spacing.md`, 상하 `spacing.compact`
- 문구: Pretendard Medium `font-size.subhead`, `color.text.inverse`, 1줄 말줄임
- 아이콘: `18×18`, `ic_check_circle` (`success`), `color.status.danger` (`error`)
