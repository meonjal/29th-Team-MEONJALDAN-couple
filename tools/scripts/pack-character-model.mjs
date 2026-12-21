// 3D 캐릭터 원본 뷰어(viewer.html)에서 메시·담요 데이터를 꺼내 앱이 읽는 model.bin으로 묶는다.
// 사용법: node tools/scripts/pack-character-model.mjs <viewer.html> <bunny|cat> <출력 경로>
// 형식(리틀 엔디언): "KDCM" · u32 버전 · u32 캐릭터(0 토끼, 1 고양이) · u32 메시 길이 · u32 담요 길이 · 메시 · 담요
import { readFileSync, writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

const VERSION = 1;
const CHARACTERS = {
  bunny: { key: 'Bunny', id: 0 },
  cat: { key: 'Cat', id: 1 },
};

export function packCharacterModel(html, name) {
  const character = CHARACTERS[name];
  if (!character) throw new Error(`알 수 없는 캐릭터: ${name}`);

  const line = html.split('\n').find((text) => text.startsWith('const pack='));
  if (!line) throw new Error('viewer.html에서 pack 데이터를 찾지 못했습니다.');
  const pack = JSON.parse(
    line.slice(line.indexOf('{'), line.lastIndexOf('}') + 1),
  );
  const source = pack[character.key];
  if (!source?.mesh || !source?.cloth)
    throw new Error(`${name} 메시·담요 데이터가 없습니다.`);

  const mesh = Buffer.from(source.mesh, 'base64');
  const cloth = Buffer.from(source.cloth, 'base64');
  const header = Buffer.alloc(20);
  header.write('KDCM', 0, 'ascii');
  [VERSION, character.id, mesh.length, cloth.length].forEach((value, index) =>
    header.writeUInt32LE(value, 4 + index * 4),
  );
  return Buffer.concat([header, mesh, cloth]);
}

if (
  process.argv[1] &&
  import.meta.url === pathToFileURL(process.argv[1]).href
) {
  const [input, name, output] = process.argv.slice(2);
  if (!input || !name || !output) {
    console.error(
      '사용법: node pack-character-model.mjs <viewer.html> <bunny|cat> <출력 경로>',
    );
    process.exit(1);
  }
  const packed = packCharacterModel(readFileSync(input, 'utf8'), name);
  writeFileSync(output, packed);
  console.log(`${output} (${packed.length} bytes)`);
}
