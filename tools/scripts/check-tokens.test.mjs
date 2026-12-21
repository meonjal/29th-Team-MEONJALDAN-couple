import assert from 'node:assert/strict';
import test from 'node:test';
import { checkSource, readTokens } from './check-tokens.mjs';

const tokens = readTokens(
  {
    color: {
      neutral: { 0: { $value: '#FFFFFF' }, 900: { $value: '#191A1F' } },
    },
    spacing: { compact: { $value: '12px' }, md: { $value: '16px' } },
    radius: { lg: { $value: '16px' } },
    'font-size': { xs: { $value: '11px' } },
  },
  {
    color: {
      bg: { 'nav-fade': { $value: '{color.neutral.0}' } },
      text: { primary: { $value: '{color.neutral.900}' } },
    },
  },
);
const messages = (text, language) =>
  checkSource(text, language, tokens).violations.map(
    ({ line, message }) => `${line}: ${message}`,
  );

const violating = {
  swift: [
    ['.padding(16)', 'Tokens.spacingMd'],
    ['.padding(.horizontal, 12)', 'Tokens.spacingCompact'],
    ['.padding(\n  .top,\n  isOpen ? 16 : 0\n)', 'Tokens.spacingMd'],
    ['VStack(alignment: .leading, spacing: 16) {', 'Tokens.spacingMd'],
    ['RoundedRectangle(cornerRadius: 16)', 'Tokens.radiusLg'],
    ['.font(.system(size: 11))', 'Tokens.fontSizeXs'],
    ['CoupleFont.font(.pretendardMedium, size: 11)', 'Tokens.fontSizeXs'],
    ['Color(red: 0.1, green: 0.1, blue: 0.1)', 'Tokens.color'],
    ['Color(.sRGB, red: 0.1, green: 0.1, blue: 0.1)', 'Tokens.color'],
    ['.foregroundStyle(.white)', 'Tokens.colorBgNavFade'],
  ],
  kt: [
    ['Modifier.padding(16.dp)', 'Tokens.spacingMd'],
    ['.padding(\n  start = 12.dp,\n)', 'Tokens.spacingCompact'],
    ['PaddingValues(horizontal = 16.dp)', 'Tokens.spacingMd'],
    ['Arrangement.spacedBy(12.dp)', 'Tokens.spacingCompact'],
    ['RoundedCornerShape(16.dp)', 'Tokens.radiusLg'],
    ['RoundedCornerShape(50)', '값이 같은 토큰이 없습니다'],
    ['fontSize = 11.sp,', 'Tokens.fontSizeXs'],
    ['Color(0xff191a1f)', 'Tokens.colorTextPrimary'],
    ['Color.White', 'Tokens.colorBgNavFade'],
  ],
};
for (const [language, cases] of Object.entries(violating)) {
  for (const [source, hint] of cases) {
    test(`${language}: ${source.replace(/\s+/g, ' ')} 를 찾아 토큰을 알려준다`, () => {
      const found = messages(source, language);
      assert.equal(found.length, 1);
      assert.ok(found[0].includes(hint), found[0]);
    });
  }
}

const allowed = {
  swift: [
    '.padding(.horizontal, Tokens.spacingMd)',
    '.padding(Tokens.spacingMd * 2)',
    '.padding(2 * Tokens.spacingMd)',
    'HStack(spacing: 0) {\n  Text("a").frame(width: 24)',
    'HStack(spacing: Tokens.spacingMd) {\n  foo(12)',
    '.frame(width: 24, height: 24)',
    'MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)',
    'Color.clear',
    '// .padding(16)',
    'Text("padding .padding(16)")',
  ],
  kt: [
    'Modifier.padding(horizontal = Tokens.spacingMd)',
    'Modifier.padding(0.dp)',
    'RoundedCornerShape(Tokens.radiusLg)',
    'Modifier.size(24.dp)',
    'Color.Transparent',
    'Tokens.colorBgNavFade.copy(alpha = 0.5f)',
    '/* Color(0xff191a1f) */',
  ],
};
for (const [language, sources] of Object.entries(allowed)) {
  for (const source of sources) {
    test(`${language}: ${source.replace(/\s+/g, ' ')} 는 통과한다`, () => {
      assert.deepEqual(messages(source, language), []);
    });
  }
}

test('이유를 적은 예외는 같은 줄과 바로 윗줄에서 통과한다', () => {
  assert.deepEqual(
    messages('.padding(16) // tokens-ignore: 로고 여백', 'swift'),
    [],
  );
  assert.deepEqual(
    messages('// tokens-ignore: 로고 여백\n.padding(16)', 'swift'),
    [],
  );
});

test('같은 줄의 예외는 다음 줄까지 적용되지 않는다', () => {
  const found = messages(
    '.padding(16) // tokens-ignore: 로고\n.padding(16)',
    'swift',
  );
  assert.equal(found.length, 1);
  assert.match(found[0], /^2:/);
});

test('이유가 없는 예외는 실패한다', () => {
  assert.match(
    messages('.padding(16) // tokens-ignore', 'swift')[0],
    /이유가 없습니다/,
  );
});

test('여러 줄 주석과 문자열 뒤에서도 줄 번호가 맞다', () => {
  assert.match(
    messages('/* a\n b */\nval s = "x"\n.padding(16.dp)', 'kt')[0],
    /^4:/,
  );
});

test('정사각형 크기는 위반이 아니라 목록으로 돌려준다', () => {
  assert.deepEqual(
    checkSource('.frame(width: 24, height: 24)', 'swift', tokens).sizes,
    [24],
  );
  assert.deepEqual(checkSource('.size(60.dp)', 'kt', tokens).sizes, [60]);
});
