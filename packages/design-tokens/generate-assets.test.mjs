import assert from 'node:assert/strict';
import test from 'node:test';
import {
  MAX_ANDROID_PATH_LEN,
  convertSvgToVectorDrawable,
  escapeXml,
  toAndroidColor,
  toAndroidFontName,
  validateFontNameTableBuffer,
} from './generate-assets.mjs';

test('toAndroidColor converts hex, 8-digit RGBA, short hex, and named colors', () => {
  assert.equal(toAndroidColor('none'), null);
  assert.equal(toAndroidColor(null), null);
  assert.equal(toAndroidColor('white'), '#FFFFFFFF');
  assert.equal(toAndroidColor('black'), '#FF000000');
  assert.equal(toAndroidColor('#191a1f'), '#FF191A1F');
  assert.equal(toAndroidColor('#abc'), '#FFAABBCC');
  assert.equal(toAndroidColor('#191a1f80'), '#80191A1F');
  assert.throws(() => toAndroidColor('currentColor'), /Unsupported SVG color/);
});

test('convertSvgToVectorDrawable handles multicolor, evenodd, oversized path skip, and px units', () => {
  const hugePath = 'M0 0' + 'L1 1'.repeat(MAX_ANDROID_PATH_LEN);
  const svg = `
    <svg width="24px" height="24px" viewBox="0,0,24,24" xmlns="http://www.w3.org/2000/svg">
      <path d="M0 0H10V10Z" fill="#191A1F" fill-rule="evenodd" />
      <path d="M2 2H8V8Z" fill="white" />
      <path d="${hugePath}" stroke="#191A1F" stroke-width="0.5" />
    </svg>
  `;
  const result = convertSvgToVectorDrawable(svg, 'ic_test');
  assert.equal(result.isMulticolor, true);
  assert.match(result.xml, /android:width="24dp"/);
  assert.match(result.xml, /android:viewportWidth="24"/);
  assert.match(result.xml, /android:fillType="evenOdd"/);
  assert.doesNotMatch(result.xml, /L1 1L1 1L1 1/);
});

test('convertSvgToVectorDrawable rejects unsupported primitive shapes', () => {
  const svg = `<svg width="24" height="24" viewBox="0 0 24 24"><circle cx="12" cy="12" r="4" fill="#000000" /></svg>`;
  assert.throws(
    () => convertSvgToVectorDrawable(svg, 'ic_circle'),
    /Unsupported SVG element <circle>/,
  );
});

test('validateFontNameTableBuffer checks required OpenType name IDs and buffer bounds', () => {
  const buildFakeFont = (nameIds) => {
    const headerSize = 12 + 16; // 1 table
    const nameOffset = headerSize;
    const nameTableSize = 6 + nameIds.length * 12;
    const buf = Buffer.alloc(nameOffset + nameTableSize);
    buf.writeUInt16BE(1, 4); // numTables = 1
    buf.write('name', 12, 4, 'ascii');
    buf.writeUInt32BE(nameOffset, 12 + 8);
    buf.writeUInt16BE(nameIds.length, nameOffset + 2);
    nameIds.forEach((id, idx) => {
      buf.writeUInt16BE(id, nameOffset + 6 + idx * 12 + 6);
    });
    return buf;
  };

  assert.doesNotThrow(() =>
    validateFontNameTableBuffer(buildFakeFont([1, 2, 4, 6]), 'Valid.ttf'),
  );
  assert.throws(
    () => validateFontNameTableBuffer(buildFakeFont([2, 6]), 'Missing.ttf'),
    /Family Name \(nid=1\)/,
  );
  assert.throws(
    () => validateFontNameTableBuffer(Buffer.alloc(8), 'Short.ttf'),
    /Invalid font file/,
  );
});

test('toAndroidFontName converts PascalCase and hyphenated names to snake_case', () => {
  assert.equal(toAndroidFontName('Gaegu-Bold.ttf'), 'gaegu_bold.ttf');
  assert.equal(
    toAndroidFontName('MemomentKkukkukk.ttf'),
    'memoment_kkukkukk.ttf',
  );
  assert.equal(
    toAndroidFontName('Pretendard-SemiBold.otf'),
    'pretendard_semibold.otf',
  );
});

test('escapeXml escapes XML special characters', () => {
  assert.equal(escapeXml('a&b<c>"d"'), 'a&amp;b&lt;c&gt;&quot;d&quot;');
});
