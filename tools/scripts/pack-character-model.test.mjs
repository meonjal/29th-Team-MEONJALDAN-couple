import assert from 'node:assert/strict';
import test from 'node:test';
import { packCharacterModel } from './pack-character-model.mjs';

const viewer = (pack) =>
  `<script>\nconst pack=${JSON.stringify(pack)};\n</script>`;
const base64 = (bytes) => Buffer.from(bytes).toString('base64');

test('메시와 담요 데이터를 헤더와 함께 묶는다', () => {
  const html = viewer({
    vs: '',
    fs: '',
    Cat: { mesh: base64([1, 2, 3]), cloth: base64([4, 5]) },
  });
  const packed = packCharacterModel(html, 'cat');

  assert.equal(packed.toString('ascii', 0, 4), 'KDCM');
  assert.deepEqual(
    [4, 8, 12, 16].map((offset) => packed.readUInt32LE(offset)),
    [1, 1, 3, 2],
  );
  assert.deepEqual([...packed.subarray(20)], [1, 2, 3, 4, 5]);
});

test('데이터가 없거나 알 수 없는 캐릭터면 실패한다', () => {
  assert.throws(
    () => packCharacterModel('<html></html>', 'bunny'),
    /pack 데이터/,
  );
  assert.throws(
    () => packCharacterModel(viewer({ Cat: {} }), 'cat'),
    /데이터가 없습니다/,
  );
  assert.throws(
    () => packCharacterModel(viewer({}), 'dog'),
    /알 수 없는 캐릭터/,
  );
});
