#!/usr/bin/env node
/**
 * 네이티브 앱의 모듈 경계를 검사한다. (TS의 Nx 경계 규칙에 해당)
 * - Android: feature 모듈은 다른 feature 모듈에 의존하지 않는다.
 * - iOS: CoupleKit의 Feature 타깃은 다른 Feature 타깃에 의존하지 않는다.
 * - 디자인 시스템·네트워크(core) 모듈은 feature에 의존하지 않는다.
 */
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { join, resolve } from 'node:path';

const root = resolve(import.meta.dirname, '../..');
const errors = [];

// Android
const featureRoot = join(root, 'apps/android/feature');
const coreRoot = join(root, 'apps/android/core');
const gradleFiles = (dir) =>
  existsSync(dir)
    ? readdirSync(dir, { withFileTypes: true })
        .filter((entry) => entry.isDirectory())
        .map((entry) => ({
          name: entry.name,
          file: join(dir, entry.name, 'build.gradle.kts'),
        }))
        .filter(({ file }) => existsSync(file))
    : [];

for (const { name, file } of gradleFiles(featureRoot)) {
  for (const [, other] of readFileSync(file, 'utf8').matchAll(
    /project\(":feature:([\w-]+)"\)/g,
  )) {
    if (other !== name) {
      errors.push(
        `apps/android/feature/${name}/build.gradle.kts: feature:${name}가 feature:${other}에 의존합니다. ` +
          'feature끼리는 의존하지 않습니다. 공통 코드는 core 모듈로 옮기고, 화면 연결은 app 모듈에서 하세요.',
      );
    }
  }
}
for (const { name, file } of gradleFiles(coreRoot)) {
  if (/project\(":feature:/.test(readFileSync(file, 'utf8'))) {
    errors.push(
      `apps/android/core/${name}/build.gradle.kts: core 모듈이 feature 모듈에 의존합니다. core는 feature를 몰라야 합니다. 의존 방향을 뒤집으세요.`,
    );
  }
}

// iOS (Package.swift의 .target 선언을 단순 파싱)
const packageSwift = join(root, 'apps/ios/CoupleKit/Package.swift');
if (existsSync(packageSwift)) {
  const text = readFileSync(packageSwift, 'utf8');
  const targets = [
    ...text.matchAll(
      /\.target\(\s*name:\s*"(\w+)"([\s\S]*?)\)\s*,?\s*(?=\.target|\.testTarget|\])/g,
    ),
  ];
  for (const [, name, body] of targets) {
    const deps = [...body.matchAll(/"(\w+)"/g)].map(([, dep]) => dep);
    for (const dep of deps) {
      if (name.endsWith('Feature') && dep.endsWith('Feature') && dep !== name) {
        errors.push(
          `apps/ios/CoupleKit/Package.swift: ${name}가 ${dep}에 의존합니다. Feature끼리는 의존하지 않습니다. 공통 코드는 별도 모듈로 옮기고, 화면 연결은 App 타깃에서 하세요.`,
        );
      }
      if (name === 'DesignSystem' && dep.endsWith('Feature')) {
        errors.push(
          `apps/ios/CoupleKit/Package.swift: DesignSystem이 ${dep}에 의존합니다. DesignSystem은 Feature를 몰라야 합니다.`,
        );
      }
    }
  }
}

if (errors.length > 0) {
  console.error(`네이티브 모듈 경계 위반 (${errors.length}건)\n`);
  for (const error of errors) console.error(`- ${error}`);
  process.exit(1);
}
console.log('네이티브 모듈 경계 검사 통과');
