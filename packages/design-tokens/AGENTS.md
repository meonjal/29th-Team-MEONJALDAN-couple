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
- 토큰이 없는 종류(아이콘·버튼 크기, 줄 높이 등)는 숫자로 적는다. 간격 토큰을 크기에 쓰지 않는다. `pnpm tokens:check`가 여러 파일에서 반복되는 크기를 토큰 후보로 알려주면 디자이너와 Figma 변수 추가를 상의한다.
- 현재 `tokens/`의 값은 자리표시자다. 디자이너가 Figma 내보내기 파일로 교체한다.
- 다크 모드(Figma 모드)는 아직 지원하지 않는다. 필요해지면 모드별 파일과 생성 설정을 추가한다.

## 공용 에셋 (`assets/`)

```
packages/design-tokens/assets/   ← 원본 (SSOT: icons/*.svg, images/*.png, fonts/*.{ttf,otf})
  → pnpm assets:generate (generate-assets.mjs)
apps/ios/App/Resources/Assets.xcassets/*.imageset/
apps/ios/App/Resources/Fonts/
apps/android/core/designsystem/src/main/res/drawable/
apps/android/core/designsystem/src/main/res/font/
```

- 아이콘·폰트 등 작고 고정된 UI 에셋은 `packages/design-tokens/assets/`에만 추가·수정하고 `pnpm assets:generate`를 실행한다. iOS·Android 폴더를 직접 편집하지 않는다.
- 앱 아이콘 원본은 `assets/app-icon/`에 둔다. 생성 스크립트가 다루지 않으므로 바꾸면 iOS `AppIcon.appiconset/AppIcon.png`(1024, 투명 없음)와 Android `app/src/main/res/drawable/ic_launcher_foreground.xml`을 함께 고친다.
- 캐릭터 고해상도 이미지(PNG/WebP)·3D 모델(`model-v1.bin`)·아이템 등 대용량/동적 에셋은 Cloudflare R2 `kongdak-assets` 버킷(`https://kongdak-cdn.meonjal.app`)에 올리고 앱에서 디스크·메모리 캐시와 함께 원격 로드한다.
- 스플래시 로고(`ic_splash_ios`, `ic_splash_android`)는 OS가 앱 코드보다 먼저 그리므로 글자를 패스로 바꿔 넣는다. 배경색은 `color.bg.page`와 같은 값을 iOS `LaunchBackground.colorset`, Android `values/colors.xml`의 `splash_background`에 직접 둔다. 토큰 값이 바뀌면 함께 고친다.
- `generate-assets.mjs`는 SVG→Android VectorDrawable 변환(30,000자 초과 서브픽셀 패스 자동 필터링 — AAPT2 32KB 한도 안전 마진), 다색/단색 아이콘의 iOS `template-rendering-intent` 자동 판별, 폰트 OpenType `name` 테이블(`nid=1/4/6`) 무결성 검증을 자동으로 수행한다.

## 컴포넌트 명세

`components/<Name>.md`에 속성·상태·토큰 사용을 적고, iOS(`DesignSystem/Components`)와 Android(`core/designsystem/components`)가 같은 이름과 속성으로 구현한다.
새 컴포넌트는 명세를 먼저 쓰고 두 플랫폼을 같은 PR에서 구현한다.
