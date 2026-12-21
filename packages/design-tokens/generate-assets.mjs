import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const repoRoot = path.resolve(__dirname, '../..');

const ASSETS_ROOT = path.join(__dirname, 'assets');
const ICONS_SRC = path.join(ASSETS_ROOT, 'icons');
const IMAGES_SRC = path.join(ASSETS_ROOT, 'images');
const FONTS_SRC = path.join(ASSETS_ROOT, 'fonts');

const IOS_XCASSETS = path.join(
  repoRoot,
  'apps/ios/App/Resources/Assets.xcassets',
);
const IOS_FONTS = path.join(repoRoot, 'apps/ios/App/Resources/Fonts');
const ANDROID_DRAWABLE = path.join(
  repoRoot,
  'apps/android/core/designsystem/src/main/res/drawable',
);
const ANDROID_FONT = path.join(
  repoRoot,
  'apps/android/core/designsystem/src/main/res/font',
);

export const MAX_ANDROID_PATH_LEN = 30000;

function ensureDir(dir) {
  fs.mkdirSync(dir, { recursive: true });
}

function listFiles(dir, exts) {
  if (!fs.existsSync(dir)) return [];
  return fs
    .readdirSync(dir)
    .filter((f) => exts.some((ext) => f.toLowerCase().endsWith(ext)))
    .sort();
}

function parseAttr(tagStr, attrName) {
  const re = new RegExp(`\\b${attrName}\\s*=\\s*"([^"]*)"`, 'i');
  const m = tagStr.match(re);
  return m ? m[1] : null;
}

export function escapeXml(value) {
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function parseNumericDimension(raw, fallback) {
  const cleaned = (raw ?? fallback).trim().replace(/px$/i, '');
  if (!/^\d+(\.\d+)?$/.test(cleaned)) {
    throw new Error(`[assets] Invalid numeric SVG dimension: "${raw}"`);
  }
  return cleaned;
}

export function toAndroidColor(c) {
  if (!c || c.toLowerCase() === 'none') return null;
  const trimmed = c.trim();
  if (trimmed.toLowerCase() === 'white') return '#FFFFFFFF';
  if (trimmed.toLowerCase() === 'black') return '#FF000000';
  if (/^#[0-9a-f]{6}$/i.test(trimmed)) {
    return `#FF${trimmed.slice(1).toUpperCase()}`;
  }
  if (/^#[0-9a-f]{8}$/i.test(trimmed)) {
    // CSS #RRGGBBAA -> Android #AARRGGBB
    const rgb = trimmed.slice(1, 7).toUpperCase();
    const alpha = trimmed.slice(7, 9).toUpperCase();
    return `#${alpha}${rgb}`;
  }
  if (/^#[0-9a-f]{3}$/i.test(trimmed)) {
    const r = trimmed[1] + trimmed[1];
    const g = trimmed[2] + trimmed[2];
    const b = trimmed[3] + trimmed[3];
    return `#FF${(r + g + b).toUpperCase()}`;
  }
  throw new Error(`[assets] Unsupported SVG color format: "${c}"`);
}

export function convertSvgToVectorDrawable(svgContent, iconName) {
  const svgTagMatch = svgContent.match(/<svg\b[^>]*>/i);
  if (!svgTagMatch) {
    throw new Error(`[assets] Invalid SVG (missing <svg> tag): ${iconName}`);
  }
  const unsupportedShape = svgContent.match(
    /<(circle|rect|ellipse|polygon|polyline|line)\b/i,
  );
  if (unsupportedShape) {
    throw new Error(
      `[assets] Unsupported SVG element <${unsupportedShape[1]}> in ${iconName}; convert shapes to <path> in Figma before exporting`,
    );
  }

  const svgTag = svgTagMatch[0];
  const viewBox = (parseAttr(svgTag, 'viewBox') ?? '0 0 24 24')
    .trim()
    .split(/[\s,]+/);
  const vw = parseNumericDimension(viewBox[2], '24');
  const vh = parseNumericDimension(viewBox[3], '24');
  const width = parseNumericDimension(parseAttr(svgTag, 'width'), vw);
  const height = parseNumericDimension(parseAttr(svgTag, 'height'), vh);

  const pathMatches = [...svgContent.matchAll(/<path\b[^>]*\/?>/gi)];
  const distinctColors = new Set();
  const lines = [
    '<vector xmlns:android="http://schemas.android.com/apk/res/android"',
    `    android:width="${width}dp"`,
    `    android:height="${height}dp"`,
    `    android:viewportWidth="${vw}"`,
    `    android:viewportHeight="${vh}">`,
  ];

  for (const match of pathMatches) {
    const tag = match[0];
    const d = parseAttr(tag, 'd') ?? '';
    const fill = toAndroidColor(parseAttr(tag, 'fill'));
    const stroke = toAndroidColor(parseAttr(tag, 'stroke'));
    if (fill) distinctColors.add(fill);
    if (stroke) distinctColors.add(stroke);

    if (d.length > MAX_ANDROID_PATH_LEN) {
      // Android AAPT2 rejects pathData strings > 32,767 bytes (e.g. sub-pixel texture strokes).
      continue;
    }

    const strokeWidth = parseAttr(tag, 'stroke-width');
    const fillRule = parseAttr(tag, 'fill-rule');
    const attrs = [];
    if (fill) attrs.push(`android:fillColor="${fill}"`);
    if (fillRule && fillRule.toLowerCase() === 'evenodd') {
      attrs.push('android:fillType="evenOdd"');
    }
    if (stroke) {
      const normalizedStrokeWidth = parseNumericDimension(strokeWidth, '1');
      attrs.push(`android:strokeColor="${stroke}"`);
      attrs.push(`android:strokeWidth="${normalizedStrokeWidth}"`);
      attrs.push('android:strokeLineCap="round"');
      attrs.push('android:strokeLineJoin="round"');
    }
    attrs.push(`android:pathData="${escapeXml(d)}"`);

    lines.push('    <path');
    attrs.forEach((attr, idx) => {
      const suffix = idx === attrs.length - 1 ? ' />' : '';
      lines.push(`        ${attr}${suffix}`);
    });
  }

  lines.push('</vector>');
  return {
    xml: `${lines.join('\n')}\n`,
    isMulticolor: distinctColors.size > 1,
  };
}

/**
 * OpenType/TrueType `name` 테이블을 검사해 iOS UIFont 무음 폴백의 원인이 되는
 * NameID 1(Family), 4(Full Name), 6(PostScript) 누락을 사전에 차단한다.
 */
export function validateFontNameTableBuffer(buf, fontLabel) {
  if (buf.length < 12) {
    throw new Error(`[assets] Invalid font file: ${fontLabel}`);
  }
  const numTables = buf.readUInt16BE(4);
  if (12 + numTables * 16 > buf.length) {
    throw new Error(`[assets] Truncated font table directory: ${fontLabel}`);
  }
  let nameOffset = -1;
  for (let i = 0; i < numTables; i++) {
    const rec = 12 + i * 16;
    const tag = buf.toString('ascii', rec, rec + 4);
    if (tag === 'name') {
      nameOffset = buf.readUInt32BE(rec + 8);
      break;
    }
  }
  if (nameOffset < 0 || nameOffset + 6 > buf.length) {
    throw new Error(
      `[assets] Missing or truncated OpenType name table: ${fontLabel}`,
    );
  }
  const count = buf.readUInt16BE(nameOffset + 2);
  if (nameOffset + 6 + count * 12 > buf.length) {
    throw new Error(`[assets] Truncated OpenType name records: ${fontLabel}`);
  }
  const foundNameIds = new Set();
  for (let i = 0; i < count; i++) {
    const rec = nameOffset + 6 + i * 12;
    const nameId = buf.readUInt16BE(rec + 6);
    foundNameIds.add(nameId);
  }
  const required = [
    [1, 'Family Name (nid=1)'],
    [4, 'Full Name (nid=4)'],
    [6, 'PostScript Name (nid=6)'],
  ];
  const missing = required
    .filter(([id]) => !foundNameIds.has(id))
    .map(([, label]) => label);
  if (missing.length > 0) {
    throw new Error(
      `[assets] Font ${fontLabel} is missing OpenType name entries: ${missing.join(', ')}`,
    );
  }
}

export function validateFontNameTable(filePath) {
  validateFontNameTableBuffer(
    fs.readFileSync(filePath),
    path.basename(filePath),
  );
}

export function toAndroidFontName(filename) {
  const ext = path.extname(filename).toLowerCase();
  const base = path.basename(filename, path.extname(filename));
  const snake = base
    .replace(/([a-z0-9])([A-Z])/g, '$1_$2')
    .replace(/[-\s]+/g, '_')
    .toLowerCase()
    .replace(/semi_bold/g, 'semibold');
  return `${snake}${ext}`;
}

function writeJson(filePath, obj) {
  fs.writeFileSync(filePath, `${JSON.stringify(obj, null, 2)}\n`, 'utf8');
}

function syncIcons() {
  ensureDir(IOS_XCASSETS);
  ensureDir(ANDROID_DRAWABLE);
  const svgFiles = listFiles(ICONS_SRC, ['.svg']);
  const activeNames = new Set();

  for (const file of svgFiles) {
    const name = path.basename(file, path.extname(file));
    activeNames.add(name);
    const srcPath = path.join(ICONS_SRC, file);
    const svgContent = fs.readFileSync(srcPath, 'utf8');
    const { xml, isMulticolor } = convertSvgToVectorDrawable(svgContent, name);

    const imagesetDir = path.join(IOS_XCASSETS, `${name}.imageset`);
    ensureDir(imagesetDir);
    fs.copyFileSync(srcPath, path.join(imagesetDir, `${name}.svg`));
    writeJson(path.join(imagesetDir, 'Contents.json'), {
      images: [{ filename: `${name}.svg`, idiom: 'universal' }],
      info: { author: 'xcode', version: 1 },
      properties: {
        'preserves-vector-representation': true,
        'template-rendering-intent': isMulticolor ? 'original' : 'template',
      },
    });

    fs.writeFileSync(path.join(ANDROID_DRAWABLE, `${name}.xml`), xml, 'utf8');
  }

  return activeNames;
}

function syncImages() {
  ensureDir(IOS_XCASSETS);
  ensureDir(ANDROID_DRAWABLE);
  const pngFiles = listFiles(IMAGES_SRC, ['.png']);
  const activeNames = new Set();

  for (const file of pngFiles) {
    const name = path.basename(file, path.extname(file));
    activeNames.add(name);
    const srcPath = path.join(IMAGES_SRC, file);

    const imagesetDir = path.join(IOS_XCASSETS, `${name}.imageset`);
    ensureDir(imagesetDir);
    fs.copyFileSync(srcPath, path.join(imagesetDir, `${name}.png`));
    writeJson(path.join(imagesetDir, 'Contents.json'), {
      images: [{ filename: `${name}.png`, idiom: 'universal' }],
      info: { author: 'xcode', version: 1 },
    });

    fs.copyFileSync(srcPath, path.join(ANDROID_DRAWABLE, `${name}.png`));
  }

  return activeNames;
}

function syncFonts() {
  ensureDir(IOS_FONTS);
  ensureDir(ANDROID_FONT);
  const fontFiles = listFiles(FONTS_SRC, ['.ttf', '.otf']);
  const activeIos = new Set();
  const activeAndroid = new Set();

  for (const file of fontFiles) {
    const srcPath = path.join(FONTS_SRC, file);
    validateFontNameTable(srcPath);

    activeIos.add(file);
    fs.copyFileSync(srcPath, path.join(IOS_FONTS, file));

    const androidFile = toAndroidFontName(file);
    activeAndroid.add(androidFile);
    fs.copyFileSync(srcPath, path.join(ANDROID_FONT, androidFile));
  }

  for (const existing of listFiles(IOS_FONTS, ['.ttf', '.otf'])) {
    if (!activeIos.has(existing)) {
      fs.rmSync(path.join(IOS_FONTS, existing));
    }
  }
  for (const existing of listFiles(ANDROID_FONT, ['.ttf', '.otf'])) {
    if (!activeAndroid.has(existing)) {
      fs.rmSync(path.join(ANDROID_FONT, existing));
    }
  }

  return fontFiles.length;
}

function cleanupStaleDrawables(activeIcons, activeImages) {
  for (const entry of fs.readdirSync(IOS_XCASSETS)) {
    if (!entry.endsWith('.imageset')) continue;
    const name = entry.slice(0, -'.imageset'.length);
    if (!activeIcons.has(name) && !activeImages.has(name)) {
      fs.rmSync(path.join(IOS_XCASSETS, entry), {
        recursive: true,
        force: true,
      });
    }
  }
  for (const entry of fs.readdirSync(ANDROID_DRAWABLE)) {
    if (entry.endsWith('.xml')) {
      const name = entry.slice(0, -'.xml'.length);
      if (!activeIcons.has(name)) {
        fs.rmSync(path.join(ANDROID_DRAWABLE, entry));
      }
    } else if (entry.endsWith('.png')) {
      const name = entry.slice(0, -'.png'.length);
      if (!activeImages.has(name)) {
        fs.rmSync(path.join(ANDROID_DRAWABLE, entry));
      }
    }
  }
}

export function runGenerateAssets() {
  const activeIcons = syncIcons();
  const activeImages = syncImages();
  const fontCount = syncFonts();
  cleanupStaleDrawables(activeIcons, activeImages);

  console.log(
    `✓ 공용 에셋 동기화 완료 (아이콘 ${activeIcons.size}개, 이미지 ${activeImages.size}개, 폰트 ${fontCount}개)`,
  );
}

if (process.argv[1] && path.resolve(process.argv[1]) === __filename) {
  runGenerateAssets();
}
