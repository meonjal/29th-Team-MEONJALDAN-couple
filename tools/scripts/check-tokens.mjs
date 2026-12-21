#!/usr/bin/env node
/**
 * iOS·Android 코드에서 디자인 토큰을 쓰지 않고 직접 적은 값을 찾는다.
 * - 색·간격·모서리·글자 크기: 토큰이 있는 종류이므로 실패시키고, 값이 같은 토큰을 알려준다.
 * - 정사각형 크기(아이콘·버튼): 토큰이 없는 종류이므로 통과시키고, 여러 파일에서 반복되면 토큰 후보로 알린다.
 *
 * 꼭 필요한 예외는 같은 줄이나 바로 윗줄에 `// tokens-ignore: 이유`를 적는다.
 * 상수에 담은 값(`let gap = 16`)이나 시안과 다른 토큰을 쓴 경우는 찾지 못한다.
 */
import { globSync, readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';

const root = resolve(import.meta.dirname, '../..');

const SOURCES = [
  'apps/ios/App/**/*.swift',
  'apps/ios/CoupleKit/Sources/**/*.swift',
  'apps/android/*/src/main/**/*.kt',
  'apps/android/*/*/src/main/**/*.kt',
];
const GENERATED = /\/generated\//i;

const NAMED_COLORS =
  'white|black|red|green|blue|gray|grey|yellow|orange|pink|purple|brown|cyan|magenta|mint|teal|indigo|darkgray|lightgray|dkgray|ltgray';

const COLOR = {
  swift: [
    /\b(?:UI)?Color\(\s*(?:\.\w+\s*,\s*)?(?:red|white|hue|hex|displayP3Red)\s*:/g,
    new RegExp(`\\bColor\\.(?:${NAMED_COLORS})\\b`, 'g'),
    new RegExp(
      `\\.(?:foregroundStyle|foregroundColor|background|fill|stroke|strokeBorder|tint)\\(\\s*\\.(?:${NAMED_COLORS})\\b`,
      'g',
    ),
  ],
  kt: [
    /\bColor\(\s*(?:0x[\da-f_]+|\d|(?:red|color|value)\s*=\s*[\d.])/gi,
    new RegExp(`\\bColor\\.(?:${NAMED_COLORS})\\b`, 'gi'),
  ],
};

// call: 괄호 안 전체를 본다. value: 바로 뒤에 오는 값 하나만 본다.
const DIMENSIONS = {
  swift: [
    { group: 'spacing', call: /\.padding\(/g },
    { group: 'spacing', value: /\b(?:spacing|minLength)\s*:/g },
    { group: 'radius', call: /\.cornerRadius\(/g },
    { group: 'radius', value: /\bcornerRadius\s*:/g },
    {
      group: 'font-size',
      value: /(?:\.system|\.custom|\.font)\([^()]*?\bsize\s*:/g,
    },
  ],
  kt: [
    {
      group: 'spacing',
      call: /(?:\.padding|\bPaddingValues|\bspacedBy)\(/g,
    },
    { group: 'radius', call: /\bRoundedCornerShape\(/g, bare: true },
    { group: 'radius', value: /\bcornerRadius\s*=/g },
    { group: 'font-size', value: /\bfontSize\s*=/g },
  ],
};

const LABELS = {
  color: '색',
  spacing: '간격',
  radius: '모서리',
  'font-size': '글자 크기',
};

const tokenName = (path) =>
  `Tokens.${path
    .join('-')
    .replace(/-+(\w)/g, (_, char) => char.toUpperCase())}`;

/** 토큰 JSON을 `{ group, name, value }` 목록으로 펼친다. 색은 의미 토큰만 담는다. */
export function readTokens(primitive, semantic) {
  const flatten = (node, path = []) =>
    Object.entries(node).flatMap(([key, child]) => {
      if (key.startsWith('$') || typeof child !== 'object') return [];
      const next = [...path, key];
      return '$value' in child
        ? [{ path: next, value: child.$value }]
        : flatten(child, next);
    });

  const primitives = flatten(primitive);
  const semantics = flatten(semantic);
  const values = new Map(
    [...primitives, ...semantics].map(({ path, value }) => [
      path.join('.'),
      value,
    ]),
  );
  const resolveValue = (value) => {
    const reference = /^\{(.+)\}$/.exec(value)?.[1];
    return reference ? resolveValue(values.get(reference) ?? '') : value;
  };

  return [
    ...primitives.filter(({ path }) => path[0] !== 'color'),
    ...semantics,
  ].map(({ path, value }) => {
    const resolved = String(resolveValue(value));
    return {
      group: path[0],
      name: tokenName(path),
      value:
        path[0] === 'color' ? resolved.toUpperCase() : parseFloat(resolved),
    };
  });
}

/** 주석과 문자열을 같은 길이의 공백으로 바꿔 줄 번호와 위치를 유지한다. */
const maskCommentsAndStrings = (text) =>
  text.replace(
    /"""[\s\S]*?"""|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])'|\/\/[^\n]*|\/\*[\s\S]*?\*\//g,
    (match) => match.replace(/[^\n]/g, ' '),
  );

/** `start`부터 짝이 맞는 닫는 괄호 앞까지 돌려준다. `single`이면 첫 쉼표에서 멈춘다. */
function readExpression(code, start, single) {
  let depth = 0;
  for (let index = start; index < code.length; index += 1) {
    const char = code[index];
    if ('([{'.includes(char)) depth += 1;
    if (')]}'.includes(char)) {
      if (depth === 0) return code.slice(start, index);
      depth -= 1;
    }
    if (single && depth === 0 && (char === ',' || char === '\n')) {
      if (code.slice(start, index).trim()) return code.slice(start, index);
    }
  }
  return code.slice(start);
}

/** 0이 아닌 숫자를 찾는다. 배율(`x * 2`), 비교(`n > 1`), 첨자(`a[1]`)는 디자인 값이 아니다. */
function* readNumbers(expression, language, bare) {
  const pattern =
    language === 'kt' && !bare
      ? /(?<![\w.])(\d+(?:\.\d+)?)\.(?:dp|sp)\b/g
      : /(?<![\w.[])(?<![*/<>=]\s*)(\d+(?:\.\d+)?)(?:\.dp)?(?![\w.])(?!\s*[*/<>=])/g;
  for (const match of expression.matchAll(pattern)) {
    if (Number(match[1]) !== 0) {
      yield { offset: match.index, value: Number(match[1]) };
    }
  }
}

function suggest(tokens, group, value) {
  const names = tokens
    .filter((token) => token.group === group && token.value === value)
    .map(({ name }) => name);
  if (names.length > 0) return `값이 같은 토큰: ${names.join(', ')}`;
  return '값이 같은 토큰이 없습니다. 시안 값이 맞는지 확인하고, 필요하면 Figma에 토큰을 추가하세요';
}

const colorValue = (source) => {
  const hex = /0x(?:ff)?([\da-f]{6})\b/i.exec(source)?.[1];
  if (hex) return `#${hex.toUpperCase()}`;
  if (/\.white\b/i.test(source)) return '#FFFFFF';
  return undefined;
};

/** 파일 하나를 검사해 위반과 정사각형 크기를 돌려준다. */
export function checkSource(text, language, tokens) {
  const code = maskCommentsAndStrings(text);
  const lines = text.split('\n');
  const lineAt = (index) => code.slice(0, index).split('\n').length;
  const found = new Map();

  for (const pattern of COLOR[language]) {
    for (const match of code.matchAll(pattern)) {
      const source = match[0].trim();
      const value = colorValue(source);
      found.set(match.index, {
        group: 'color',
        text: source,
        hint: value
          ? suggest(tokens, 'color', value)
          : '용도에 맞는 색 토큰(Tokens.color…)을 쓰세요',
      });
    }
  }

  for (const { group, call, value: single, bare } of DIMENSIONS[language]) {
    for (const match of code.matchAll(call ?? single)) {
      const start = match.index + match[0].length;
      const expression = readExpression(code, start, Boolean(single));
      for (const { offset, value } of readNumbers(expression, language, bare)) {
        found.set(start + offset, {
          group,
          text: String(value),
          hint: suggest(tokens, group, value),
        });
      }
    }
  }

  const violations = [];
  for (const [index, { group, text: source, hint }] of [...found].sort(
    ([a], [b]) => a - b,
  )) {
    const line = lineAt(index);
    const current = /\/\/\s*tokens-ignore\b:?(.*)/.exec(lines[line - 1]);
    const previous = /^\s*\/\/\s*tokens-ignore\b:?(.*)/.exec(
      lines[line - 2] ?? '',
    );
    const ignore = current ?? previous;
    if (ignore?.[1].trim()) continue;
    violations.push({
      line,
      message: ignore
        ? 'tokens-ignore에 이유가 없습니다. `// tokens-ignore: 이유`로 적으세요'
        : `${LABELS[group]} 값을 직접 적었습니다 (${source}). ${hint}`,
    });
  }

  const squarePattern =
    language === 'swift'
      ? /\.frame\(\s*width:\s*(\d+)\s*,\s*height:\s*\1\s*\)/g
      : /\.(?:size|requiredSize)\(\s*(\d+)\.dp\s*\)/g;
  const sizes = [...code.matchAll(squarePattern)].map(([, size]) =>
    Number(size),
  );
  return { violations, sizes };
}

function main() {
  const readJson = (name) =>
    JSON.parse(
      readFileSync(join(root, 'packages/design-tokens/tokens', name), 'utf8'),
    );
  const tokens = readTokens(
    readJson('primitive.tokens.json'),
    readJson('semantic.tokens.json'),
  );
  const files = globSync(SOURCES, { cwd: root })
    .filter((file) => !GENERATED.test(file))
    .sort();
  if (files.length === 0) {
    console.error('검사할 Swift·Kotlin 파일을 찾지 못했습니다.');
    process.exit(1);
  }

  const errors = [];
  const sizeFiles = new Map();
  for (const file of files) {
    const language = file.endsWith('.swift') ? 'swift' : 'kt';
    const { violations, sizes } = checkSource(
      readFileSync(join(root, file), 'utf8'),
      language,
      tokens,
    );
    for (const { line, message } of violations) {
      errors.push(`${file}:${line}: ${message}`);
    }
    for (const size of new Set(sizes)) {
      const key = `${language === 'swift' ? 'iOS' : 'Android'} ${size}`;
      sizeFiles.set(key, [...(sizeFiles.get(key) ?? []), file]);
    }
  }

  const candidates = [...sizeFiles]
    .filter(([, list]) => list.length > 1)
    .map(([key, list]) => `${key}(파일 ${list.length}개)`);
  if (candidates.length > 0) {
    console.log(`참고: 반복되는 크기, 토큰 후보 — ${candidates.join(', ')}`);
  }

  if (errors.length > 0) {
    console.error(`디자인 토큰을 쓰지 않은 값 (${errors.length}건)\n`);
    for (const error of errors) console.error(`- ${error}`);
    console.error(
      '\n꼭 필요한 예외는 같은 줄이나 윗줄에 `// tokens-ignore: 이유`를 적으세요.',
    );
    process.exit(1);
  }
  console.log(`디자인 토큰 검사 통과 (파일 ${files.length}개)`);
}

if (import.meta.main) main();
