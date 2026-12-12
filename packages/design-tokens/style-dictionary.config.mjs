import StyleDictionary from 'style-dictionary';

// Figma는 px로 내보낸다. Android는 1px = 1dp(글자는 sp)로 옮긴다.
StyleDictionary.registerTransform({
  name: 'size/compose/pxToDpSp',
  type: 'value',
  transitive: true,
  filter: (token) => (token.$type ?? token.type) === 'dimension',
  transform: (token) => {
    const value = parseFloat(token.$value ?? token.value);
    return token.path[0] === 'font-size' ? `${value}.sp` : `${value}.dp`;
  },
});

// 원본: tokens/*.tokens.json (Figma Variables에서 내보낸 DTCG 형식)
// 결과: iOS·Android 앱 안의 Generated 폴더. 직접 고치지 않는다.
const sd = new StyleDictionary({
  source: ['tokens/**/*.tokens.json'],
  usesDtcg: true,
  log: { verbosity: 'default' },
  platforms: {
    ios: {
      transforms: [
        'attribute/cti',
        'name/camel',
        'color/ColorSwiftUI',
        'size/swift/remToCGFloat',
      ],
      basePxFontSize: 1,
      buildPath: '../../apps/ios/CoupleKit/Sources/DesignSystem/Generated/',
      files: [
        {
          destination: 'Tokens.swift',
          format: 'ios-swift/enum.swift',
          options: {
            className: 'Tokens',
            import: ['SwiftUI'],
            accessControl: 'public',
            outputReferences: false,
          },
        },
      ],
    },
    android: {
      transforms: [
        'attribute/cti',
        'name/camel',
        'color/composeColor',
        'size/compose/pxToDpSp',
      ],
      buildPath:
        '../../apps/android/core/designsystem/src/main/kotlin/com/meonjaldan/couple/core/designsystem/generated/',
      files: [
        {
          destination: 'Tokens.kt',
          format: 'compose/object',
          options: {
            className: 'Tokens',
            packageName: 'com.meonjaldan.couple.core.designsystem.generated',
          },
        },
      ],
    },
  },
});

await sd.cleanAllPlatforms();
await sd.buildAllPlatforms();
