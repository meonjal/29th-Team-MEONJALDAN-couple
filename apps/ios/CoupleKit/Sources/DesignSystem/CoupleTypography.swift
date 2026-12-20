import CoreText
import SwiftUI

#if canImport(UIKit)
  import UIKit
#endif

/// Figma 홈 시안의 커스텀 폰트 3종을 로드하고, 테스트 등 번들 폰트가 없는 환경에서는 시스템 폰트로 대체한다.
/// 번들 폰트 파일 경로: apps/ios/App/Resources/Fonts/
public enum CoupleFontFamily: Sendable {
  case memomentKkukkukk
  case gaeguBold
  case pretendardRegular
  case pretendardMedium
  case pretendardSemiBold

  public var postScriptName: String {
    switch self {
    case .memomentKkukkukk: "MemomentKkukkukkR"
    case .gaeguBold: "Gaegu-Bold"
    case .pretendardRegular: "Pretendard-Regular"
    case .pretendardMedium: "Pretendard-Medium"
    case .pretendardSemiBold: "Pretendard-SemiBold"
    }
  }

  fileprivate var fallbackWeight: Font.Weight {
    switch self {
    case .memomentKkukkukk, .gaeguBold: .bold
    case .pretendardRegular: .regular
    case .pretendardMedium: .medium
    case .pretendardSemiBold: .semibold
    }
  }

  fileprivate var fallbackDesign: Font.Design {
    switch self {
    case .memomentKkukkukk, .gaeguBold: .rounded
    case .pretendardRegular, .pretendardMedium, .pretendardSemiBold: .default
    }
  }
}

public enum CoupleFont {
  public static func font(_ family: CoupleFontFamily, size: CGFloat) -> Font {
    if isFontAvailable(named: family.postScriptName) {
      return .custom(family.postScriptName, size: size)
    }
    return .system(size: size, weight: family.fallbackWeight, design: family.fallbackDesign)
  }

  private static func isFontAvailable(named postScriptName: String) -> Bool {
    #if canImport(UIKit)
      return UIFont(name: postScriptName, size: 12) != nil
    #else
      let descriptor = CTFontDescriptorCreateWithNameAndSize(postScriptName as CFString, 12)
      let matched = CTFontDescriptorCreateMatchingFontDescriptor(descriptor, nil)
      return matched != nil
    #endif
  }
}
