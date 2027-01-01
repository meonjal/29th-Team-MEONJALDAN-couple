# RecordSheet

홈 FAB로 여는 "남기기" 바텀시트. 오늘의 질문 카드와 자유 기록 버튼을 보여 준다. 열고 닫는 상태, 딤, 끌어서 닫기는 화면(HomeFeature)이 맡고, 이 컴포넌트는 시트 본문만 그린다.

| 플랫폼  | 구현                                                                                                                                                                                                                   |
| ------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| iOS     | `RecordSheet(question:items:onQuestionAction:onSelectItem:)` — [RecordSheet.swift](../../../apps/ios/CoupleKit/Sources/DesignSystem/Components/RecordSheet.swift)                                                      |
| Android | `RecordSheet(question, items, onQuestionAction, onSelectItem, modifier)` — [RecordSheet.kt](../../../apps/android/core/designsystem/src/main/kotlin/com/meonjaldan/couple/core/designsystem/components/RecordSheet.kt) |

시안: Figma `콩닥` `176:1375`(상대만 답함), `739:9875`(아무도 답하지 않음), `739:10028`(나만 답함), `739:10160`(둘 다 답함).

## 속성

| 속성                | 값                                                                                                       |
| ------------------- | -------------------------------------------------------------------------------------------------------- |
| question            | `loading`(스켈레톤), `loaded(RecordSheetQuestion)`, `hidden`(카드 영역을 그리지 않음)                    |
| RecordSheetQuestion | `number`, `status`(안내 문구), `content`(질문 본문), `actionTitle`, `actionStyle`(`primary`·`secondary`) |
| items               | 자유 기록 버튼 목록. 각 항목은 `title`, `iconName`(공용 에셋 이름), `iconSize`, `accessibilityLabel`     |
| onQuestionAction    | 카드 버튼 탭                                                                                             |
| onSelectItem        | 기록 버튼 탭(항목을 넘긴다)                                                                              |

문구와 상태별 버튼은 화면이 정한다. 컴포넌트는 받은 값을 그대로 그린다.

## 토큰과 치수

| 부분              | 값                                                                                                                                                                                  |
| ----------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 시트              | `color.bg.surface`, 위쪽 모서리 `radius.xxl`, 위 `spacing.compact`·좌우 `spacing.md`·아래 `spacing.xxl` 여백, 영역 사이 `spacing.lg`                                                |
| 핸들              | `36×4`, `color.bg.muted`, `radius.full`                                                                                                                                             |
| 제목              | "오늘은 뭘 남겨볼까요?", MemomentKkukkukk `font-size.heading`(줄 높이 28), `color.text.title`, 아래 `spacing.compact`                                                               |
| 질문 카드         | `color.bg.surface`, 손그림 테두리 2(`WobblyRoundedRectangle`/`WobblyRoundedRectShape`, `radius.xl`) `color.border.brand`, 여백 `spacing.md`                                         |
| 카드 안 배치      | 글과 버튼은 아래 정렬, 간격 `spacing.compact`. 글은 번호 줄과 본문 사이 `spacing.xs`                                                                                                |
| 번호              | `#<number>`, Gaegu Bold `font-size.body`(줄 높이 24), `color.text.brand`. 안내 문구와 간격 `spacing.sm`                                                                             |
| 안내 문구         | Pretendard Regular `font-size.subhead`(줄 높이 20), `color.text.secondary`, 1줄                                                                                                     |
| 질문 본문         | MemomentKkukkukk `font-size.subtitle`(줄 높이 26), `color.text.primary`, 최대 2줄 말줄임                                                                                            |
| 카드 버튼         | 알약, 여백 `spacing.md`×`spacing.sm`, Pretendard SemiBold `font-size.subhead`. primary: `color.bg.inverse`/`color.text.inverse`, secondary: `color.bg.muted`/`color.text.secondary` |
| 스켈레톤          | 카드와 같은 테두리 안에 `color.bg.muted` 막대 2개(번호 줄, 본문)                                                                                                                    |
| "자유롭게 남기기" | Pretendard SemiBold `font-size.subhead`, `color.text.secondary`, 아래 `spacing.md`                                                                                                  |
| 기록 버튼         | 4칸 균등. `64` 원 `color.bg.page` 안에 아이콘(`color.icon.primary`), 이름까지 `spacing.sm`, 이름 Pretendard Medium `font-size.subhead` `color.text.primary`                         |
| 딤(화면)          | `color.bg.dim`                                                                                                                                                                      |

## 접근성

- 기록 버튼마다 `accessibilityLabel`(예: `사진 남기기`)을 붙인다.
- 카드 버튼의 라벨은 버튼 문구와 같다.
- 스켈레톤은 "오늘의 질문을 불러오는 중"으로 읽는다.
