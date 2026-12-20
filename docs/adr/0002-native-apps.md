# 0002. 커플 앱을 Swift·Kotlin 네이티브로 전환

- 상태: 승인
- 날짜: 2026-12-12
- 대체: [0001](0001-repo-structure.md)의 앱(Expo)·프론트 구조·api-client(TS) 관련 결정

## 배경

커플 앱을 Expo(React Native)로 시작했으나, 플랫폼별 사용 경험과 네이티브 기능을 우선해 iOS·Android를 각 플랫폼 언어로 만들기로 했다.

## 결정

### 앱

- **완전 네이티브**: iOS는 SwiftUI(`apps/ios`), Android는 Jetpack Compose(`apps/android`). 코드를 공유하지 않는다.
- KMP(Kotlin Multiplatform)는 쓰지 않는다. 공유할 로직이 적은 규모에서 iOS 빌드 복잡도를 감수할 이유가 적다.
- 백엔드(`apps/backend`)와 API 계약 원칙(백엔드 코드가 원본)은 그대로다.

### API 클라이언트

- `apps/backend/openapi.json` → OpenAPI Generator → iOS `apps/ios/APIClient`(Swift Package, swift6 생성기), Android `apps/android/core/network`(Retrofit + kotlinx.serialization).
- `pnpm api:generate` 한 번으로 둘 다 다시 만든다. 생성물은 커밋하고 CI에서 일치 여부를 검사한다.

### 디자인 시스템

- **토큰 원본은 Figma Variables**다. 내보낸 DTCG JSON을 `packages/design-tokens/tokens/`에 커밋한다.
- Style Dictionary가 iOS `Tokens.swift`(SwiftUI Color, CGFloat)와 Android `Tokens.kt`(Compose Color, dp, sp)를 만든다. px는 iOS pt, Android dp(글자는 sp)로 1:1 옮긴다.
- 컴포넌트는 플랫폼마다 구현한다. 이름과 속성은 `packages/design-tokens/components/*.md` 명세를 따라 양쪽을 맞춘다.
- cosmetic 레포의 웹 디자인 시스템과는 브랜드가 달라 공유하지 않는다.

### 모듈 구조와 경계

|               | iOS                                      | Android                               |
| ------------- | ---------------------------------------- | ------------------------------------- |
| 앱 조립       | `App/` (XcodeGen `project.yml`)          | `:app`                                |
| 디자인 시스템 | `CoupleKit` 패키지의 `DesignSystem` 타깃 | `:core:designsystem`                  |
| 네트워크      | `APIClient` 패키지(생성)                 | `:core:network`(생성 + `ApiServices`) |
| 기능          | `CoupleKit`의 `<Name>Feature` 타깃       | `:feature:<name>`                     |

- Feature끼리는 의존하지 않는다. DesignSystem·core는 Feature에 의존하지 않는다. 화면 연결은 App에서 한다.
- 강제: `tools/scripts/check-native-boundaries.mjs` (`pnpm native:check`, 각 앱 lint 타깃, 커밋 hook, CI).
- Xcode 프로젝트 파일은 XcodeGen으로 생성하고 커밋하지 않는다. `.pbxproj` 충돌을 없애고, AI가 텍스트 명세(`project.yml`)만 고치게 하기 위해서다.

### 품질 도구

|             | iOS                                          | Android                 |
| ----------- | -------------------------------------------- | ----------------------- |
| 포맷·린트   | swift-format (Xcode 내장)                    | ktlint (Spotless)       |
| 단위 테스트 | Swift Testing, `swift test`로 macOS에서 실행 | JUnit + coroutines-test |
| 빌드 검증   | `xcodebuild` (iOS 시뮬레이터 SDK)            | `assembleDebug`         |

- iOS 로직은 `CoupleKit` 패키지에 두어 시뮬레이터 없이 `swift test`로 검증한다. 그래서 패키지는 macOS도 지원 플랫폼으로 둔다.
- UI 테스트(XCUITest, Compose UI Test)와 모바일 E2E는 아직 두지 않는다.

### CI

- ubuntu job: 백엔드, Android, 생성물 일치 검사.
- macOS job: iOS가 영향을 받을 때만 돈다. macOS 러너는 비용이 커서 필요할 때만 쓴다.

## 결과

- 화면과 로직을 두 번 만든다. 리뷰·QA 부담이 커진다.
- 기존 TS 프론트 규칙(ESLint 폴더 경계, Vitest, MSW, React Query)은 couple 레포에서 빠진다.
- Figma에서 토큰을 내보내는 방법은 아직 정하지 않았다. Figma Variables REST API는 Enterprise 플랜 전용이라, 우선 플러그인으로 DTCG JSON을 내보내 커밋한다.
- 로컬 iOS 앱 빌드에는 Xcode의 iOS 플랫폼 컴포넌트가 필요하다.
