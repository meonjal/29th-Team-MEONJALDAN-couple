# android (Jetpack Compose)

루트 [AGENTS.md](../../AGENTS.md)를 먼저 따른다. 결정 배경은 [ADR 0002](../../docs/adr/0002-native-apps.md).

## 구조

```
apps/android/
├── app/                      # 앱 진입점(MainActivity). 화면 조립과 설정만 둔다
├── core/
│   ├── designsystem/         # CoupleTheme, components/. generated/Tokens.kt는 생성물
│   └── network/              # 순수 Kotlin 모듈. generated/는 OpenAPI 생성물, ApiServices.kt만 손으로 쓴다
├── feature/<name>/           # 기능 하나 = 모듈 하나 (Screen, ViewModel)
└── gradle/libs.versions.toml # 의존성 버전은 여기에만 둔다
```

- feature 모듈끼리는 의존하지 않는다. core는 feature에 의존하지 않는다. 화면 연결은 `:app`에서 한다. `pnpm native:check`가 막는다.
- 새 feature: `feature/<name>/build.gradle.kts`를 `feature/home`처럼 만들고 `settings.gradle.kts`에 `include(":feature:<name>")`, `:app` 의존성에 추가한다.
- 색·간격·모서리·글자 크기는 `Tokens`만 쓴다. 값을 하드코딩하지 않는다. `pnpm tokens:check`가 막는다. 꼭 필요한 예외는 `// tokens-ignore: 이유`를 적는다.
- ViewModel은 외부 의존(API 등)을 인터페이스로 받아 테스트에서 바꾼다. 예: `feature/home/HomeViewModel.kt`.
- 패키지 이름: `com.meonjaldan.couple.<모듈 경로>`.
- 앱 ID(`applicationId`)는 iOS 번들 ID와 같은 `app.meonjal.couple`이다. 코드 패키지 이름과 다르다.

## 명령

| 명령                         | 내용                    |
| ---------------------------- | ----------------------- |
| `pnpm nx run android:test`   | 단위 테스트             |
| `pnpm nx run android:lint`   | 모듈 경계 + ktlint 검사 |
| `pnpm nx run android:format` | ktlint 자동 수정        |
| `pnpm nx run android:build`  | 디버그 APK 빌드         |

- 에뮬레이터에서 로컬 백엔드는 `http://10.0.2.2:3000/` (`app/build.gradle.kts`의 `API_BASE_URL`).
- 로그인 전 임시 사용자 ID는 `BuildConfig.DEV_USER_ID`로 넣는다. debug는 개발 시드 사용자, release는 비워 둔다([ADR 0008](../../docs/adr/0008-temporary-user-header.md)).
- compileSdk는 Compose 요구에 맞춰 37.2다. 부족한 SDK는 첫 빌드 때 자동으로 받는다.

## Play Console 내부 테스트 업로드

main에 머지한 커밋에 `android-v<버전>` 태그를 올리면 `.github/workflows/android-release.yml`이 서명된 Release AAB를 만들어 Google Play Console 내부 테스트(`internal`) 트랙에 올린다.

```sh
git switch main && git pull
git tag android-v0.1.0
git push origin android-v0.1.0
```

- **비밀 값:** GitHub `play-internal` 환경에 둔다. 이 환경은 `android-v*` 태그에서만 쓸 수 있다.
  - `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`
  - `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` (Google Cloud 서비스 계정 JSON — Play Console에서 릴리스 관리 권한 부여)
  - `MIXPANEL_TOKEN_PROD`
- `.jks`·`.keystore` 파일과 비밀번호는 저장소에 커밋하지 않는다. 로컬 Release AAB 빌드는 환경 변수(`ANDROID_KEYSTORE_PATH` 등)를 주입해 `./gradlew :app:bundleRelease`로 실행한다.

## 테스트

- JUnit4 + kotlinx-coroutines-test. 각 모듈 `src/test/kotlin/`에 둔다.
- 반드시 테스트: ViewModel의 상태 변화, 분기가 있는 로직, 버그 재현.
- 하지 않음: 표시만 하는 Composable, 생성된 네트워크 코드.
