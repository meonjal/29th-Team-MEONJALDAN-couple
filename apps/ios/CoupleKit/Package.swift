// swift-tools-version:6.0
import PackageDescription

// 앱의 기능·디자인 시스템 모듈. App 타깃은 이 패키지를 조립만 한다.
// 규칙: Feature 모듈끼리는 서로 의존하지 않는다 (tools/scripts/check-native-boundaries.mjs가 검사).
let package = Package(
  name: "CoupleKit",
  platforms: [.iOS(.v17), .macOS(.v14)],  // macOS는 `swift test`로 로직을 빠르게 검증하기 위해 둔다.
  products: [
    .library(name: "DesignSystem", targets: ["DesignSystem"]),
    .library(name: "HomeFeature", targets: ["HomeFeature"]),
  ],
  dependencies: [
    .package(path: "../APIClient")
  ],
  targets: [
    // 3D 담요 시뮬레이션은 최적화 없이는 프레임을 맞추지 못해 디버그 빌드에서도 -O로 컴파일한다.
    .target(
      name: "DesignSystem",
      swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]
    ),
    .target(
      name: "HomeFeature",
      dependencies: [
        "DesignSystem",
        .product(name: "APIClient", package: "APIClient"),
      ]
    ),
    .testTarget(name: "DesignSystemTests", dependencies: ["DesignSystem"]),
    .testTarget(name: "HomeFeatureTests", dependencies: ["HomeFeature"]),
  ]
)
