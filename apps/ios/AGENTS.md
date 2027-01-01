# ios (SwiftUI)

루트 [AGENTS.md](../../AGENTS.md)를 먼저 따른다. 결정 배경은 [ADR 0002](../../docs/adr/0002-native-apps.md).

## 구조

```
apps/ios/
├── project.yml          # XcodeGen 명세. Couple.xcodeproj는 여기서 생성하며 커밋하지 않는다
├── App/                 # 앱 진입점. 화면 조립과 설정만 둔다
├── UITests/             # CoupleUT 스킴의 iOS 시뮬레이터 시나리오와 화면 캡처
├── CoupleKit/           # 앱 코드 Swift Package
│   ├── Package.swift
│   ├── Sources/
│   │   ├── DesignSystem/
│   │   │   ├── Generated/Tokens.swift   # 생성물. 직접 고치지 않는다
│   │   │   └── Components/              # CoupleButton 등. packages/design-tokens/components 명세를 따른다
│   │   └── <Name>Feature/               # 기능 하나 = 타깃 하나 (View, ViewModel)
│   └── Tests/<Name>FeatureTests/
└── APIClient/           # OpenAPI 생성 Swift Package. 직접 고치지 않는다
```

- Feature 타깃끼리는 의존하지 않는다. 공통 코드는 별도 타깃으로 옮기고, 화면 연결은 `App/`에서 한다. `pnpm native:check`가 막는다.
- 새 Feature: `Package.swift`에 `.target(name: "<Name>Feature", dependencies: ["DesignSystem", .product(name: "APIClient", package: "APIClient")])`와 `products`, 테스트 타깃을 추가하고 `project.yml`의 앱 의존성에 product를 추가한다.
- 색·간격·모서리·글자 크기는 `Tokens`만 쓴다. 값을 하드코딩하지 않는다. `pnpm tokens:check`가 막는다. 꼭 필요한 예외는 `// tokens-ignore: 이유`를 적는다.
- ViewModel은 `@Observable`, 외부 의존(API 등)은 프로토콜로 받아 테스트에서 바꾼다. 예: `HomeFeature/HomeViewModel.swift`.

## 명령

| 명령                       | 내용                                                       |
| -------------------------- | ---------------------------------------------------------- |
| `pnpm nx run ios:generate` | `Couple.xcodeproj` 생성 (`project.yml`을 바꾼 뒤에도 실행) |
| `pnpm nx run ios:test`     | `swift test` (macOS에서 CoupleKit 로직 테스트)             |
| `pnpm nx run ios:lint`     | 모듈 경계 + swift-format 검사                              |
| `pnpm nx run ios:format`   | swift-format 적용                                          |
| `pnpm nx run ios:build`    | 시뮬레이터용 빌드 (Xcode iOS 플랫폼 컴포넌트 필요)         |

- API 주소는 `project.yml`의 `API_BASE_URL` 빌드 설정에서 Info.plist로 들어간다.
- 로그인 전 임시 사용자 ID는 `DEV_USER_ID` 빌드 설정(Info.plist `DevUserID`)으로 넣는다. Debug는 개발 시드 사용자, Release는 비워 둔다([ADR 0008](../../docs/adr/0008-temporary-user-header.md)).

## TestFlight 업로드

main에 머지한 커밋에 `ios-v<버전>` 태그를 올리면 `.github/workflows/ios-release.yml`이 Release 빌드를 만들어 TestFlight에 올린다.

```sh
git switch main && git pull
git tag ios-v0.1.0
git push origin ios-v0.1.0
```

- **버전:** 태그의 숫자가 앱 버전이 된다. `project.yml`의 `MARKETING_VERSION`은 로컬 빌드용이다.
- **빌드 번호:** 워크플로 실행 번호에 `IOS_BUILD_NUMBER_OFFSET`을 더해 자동으로 정한다. 손으로 올려 번호가 겹치면 오프셋을 올린다.
- **비밀 값:** GitHub `testflight` 환경에 둔다. 이 환경은 `ios-v*` 태그에서만 쓸 수 있다.

| 이름                                                           | 내용                                                                                                                            |
| -------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| `IOS_DIST_CERT_P12_BASE64`, `IOS_DIST_CERT_PASSWORD`           | `Apple Distribution` 인증서와 비밀키(`.p12`), 비밀번호                                                                          |
| `IOS_PROFILE_BASE64`                                           | `Couple App Store` 프로파일                                                                                                     |
| `ASC_API_KEY_P8_BASE64`, `ASC_API_KEY_ID`, `ASC_API_ISSUER_ID` | App Store Connect **팀** API 키(`.p8`)와 키 ID, 발급자 ID. 개인 키는 발급자 ID가 없어 쓸 수 없다. 계정 소유자나 관리자가 만든다 |

`.p12`, `.mobileprovision`, `.p8`은 커밋하지 않는다. `MIXPANEL_TOKEN_PROD`는 레포 비밀 값을 쓴다.

### 맥에서 직접 올릴 때

빌드하는 맥에 인증서와 프로파일을 설치하고, Xcode에 팀(`DB2QTSWS2C`) 계정으로 로그인해 둔다. `project.yml`의 `CURRENT_PROJECT_VERSION`을 이미 올린 번호보다 크게 바꾸고 `apps/ios`에서 실행한다.

```sh
pnpm nx run ios:generate
xcodebuild -project Couple.xcodeproj -scheme Couple -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/Couple.xcarchive archive
xcodebuild -exportArchive -archivePath build/Couple.xcarchive \
  -exportPath build/export -exportOptionsPlist ExportOptions.plist
```

`ExportOptions.plist`는 IPA만 만든다. 바로 업로드하려면 복사본의 `destination`을 `upload`로 바꿔 쓴다.

## 테스트

- [UT 진행과 화면 대조](UT.md)에 홈 A/B 전환 방법, 비교 조건, 화면별 Figma 기준과 실기기 확인 항목을 정리한다.
- iOS가 변경된 PR에서는 기존 빌드 후 `CoupleUT` 스킴의 XCUITest를 실행한다. 테스트 데이터로 생성한 화면 캡처는 GitHub Actions의 `ios-ut-screens-*`에 7일간 보관한다.

- Swift Testing(`import Testing`)을 쓴다. `CoupleKit/Tests/`에 기능별로 둔다.
- 반드시 테스트: ViewModel의 상태 변화, 분기가 있는 로직, 버그 재현.
- 하지 않음: 표시만 하는 View, 생성된 APIClient.
