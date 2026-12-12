# couple

Nx + pnpm 모노레포. 구조와 결정 배경은 [docs/README.md](docs/README.md)의 ADR, 작업 규칙은 [AGENTS.md](AGENTS.md)를 본다.

## 시작하기

```sh
nvm use            # Node 24
corepack enable    # pnpm (package.json의 packageManager 버전)
pnpm install
```

네이티브 앱은 추가로 필요하다.

- iOS: Xcode 26 이상, iOS 플랫폼 컴포넌트(Xcode > Settings > Components), `brew install xcodegen`
- Android: JDK 21, Android SDK (Android Studio로 설치). 부족한 SDK 플랫폼은 첫 빌드 때 자동으로 받는다

## 실행

| 명령                        | 내용                                                                   |
| --------------------------- | ---------------------------------------------------------------------- |
| `pnpm nx serve backend`     | API 서버 http://localhost:3000/api, Swagger http://localhost:3000/docs |
| `pnpm nx run ios:generate`  | Couple.xcodeproj 생성 후 Xcode로 열어 실행                             |
| `pnpm nx run android:build` | 디버그 APK 빌드. 실행은 Android Studio로 `apps/android`를 연다         |

## 검증

| 명령                   | 내용                                                     |
| ---------------------- | -------------------------------------------------------- |
| `pnpm check`           | 바뀐 프로젝트의 lint, typecheck, test (iOS·Android 포함) |
| `pnpm e2e`             | 백엔드 E2E                                               |
| `pnpm format`          | Prettier 적용                                            |
| `pnpm docs:check`      | 문서 링크·구성 표 검사                                   |
| `pnpm api:generate`    | 백엔드 OpenAPI → Swift·Kotlin 클라이언트 재생성          |
| `pnpm tokens:generate` | 디자인 토큰 → Swift·Kotlin 재생성                        |
| `pnpm native:check`    | iOS·Android 모듈 경계 검사                               |
| `pnpm graph`           | 프로젝트 의존 관계 보기                                  |
