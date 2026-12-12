# design-tokens

루트 [AGENTS.md](../../AGENTS.md)를 먼저 따른다. 결정 배경은 [ADR 0002](../../docs/adr/0002-native-apps.md).

## 흐름

```
Figma Variables
  → (플러그인으로 DTCG JSON 내보내기)
tokens/*.tokens.json          ← 원본. Figma에서 내보낸 파일을 그대로 덮어쓴다
  → pnpm tokens:generate (Style Dictionary, style-dictionary.config.mjs)
apps/ios/CoupleKit/Sources/DesignSystem/Generated/Tokens.swift
apps/android/core/designsystem/src/main/kotlin/.../generated/Tokens.kt
```

- 토큰 값은 Figma에서 바꾼다. JSON을 손으로 고치면 다음 내보내기 때 사라진다.
- 생성된 Swift·Kotlin 파일은 직접 고치지 않는다. 커밋 hook이 토큰 변경 시 자동으로 다시 만든다.
- 이름 규칙: `color.background.default` → iOS·Android 모두 `Tokens.colorBackgroundDefault`.
- 화면에서는 의미 토큰(`color.text.primary`, `color.brand.default`)을 쓰고, 원시 토큰(`color.pink.500`)은 의미 토큰 정의에만 쓴다.
- 현재 `tokens/`의 값은 자리표시자다. 디자이너가 Figma 내보내기 파일로 교체한다.
- 다크 모드(Figma 모드)는 아직 지원하지 않는다. 필요해지면 모드별 파일과 생성 설정을 추가한다.

## 컴포넌트 명세

`components/<Name>.md`에 속성·상태·토큰 사용을 적고, iOS(`DesignSystem/Components`)와 Android(`core/designsystem/components`)가 같은 이름과 속성으로 구현한다.
새 컴포넌트는 명세를 먼저 쓰고 두 플랫폼을 같은 PR에서 구현한다.
