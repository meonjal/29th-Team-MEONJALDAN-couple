# ios (SwiftUI)

루트 [AGENTS.md](../../AGENTS.md)를 먼저 따른다. 결정 배경은 [ADR 0002](../../docs/adr/0002-native-apps.md).

## 구조

```
apps/ios/
├── project.yml          # XcodeGen 명세. Couple.xcodeproj는 여기서 생성하며 커밋하지 않는다
├── App/                 # 앱 진입점. 화면 조립과 설정만 둔다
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

## TestFlight 업로드

빌드하는 맥에 `Apple Distribution` 인증서(비밀키 포함)와 `Couple App Store` 프로파일을 설치하고, Xcode에 팀(`DB2QTSWS2C`) 계정으로 로그인해 둔다. `.p12`, `.mobileprovision`, `.p8`은 커밋하지 않는다.

1. `project.yml`의 `CURRENT_PROJECT_VERSION`을 올린다. 같은 번호는 다시 올릴 수 없다.
2. `apps/ios`에서 실행한다.

```sh
pnpm nx run ios:generate
xcodebuild -project Couple.xcodeproj -scheme Couple -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/Couple.xcarchive archive
xcodebuild -exportArchive -archivePath build/Couple.xcarchive \
  -exportPath build/export -exportOptionsPlist ExportOptions.plist
```

`ExportOptions.plist`는 IPA만 만든다. 바로 업로드하려면 복사본의 `destination`을 `upload`로 바꿔 쓴다.

## 테스트

- Swift Testing(`import Testing`)을 쓴다. `CoupleKit/Tests/`에 기능별로 둔다.
- 반드시 테스트: ViewModel의 상태 변화, 분기가 있는 로직, 버그 재현.
- 하지 않음: 표시만 하는 View, 생성된 APIClient.
