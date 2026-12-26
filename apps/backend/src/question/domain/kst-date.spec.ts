import { kstDateOf } from './kst-date';

describe('kstDateOf', () => {
  it.each([
    ['2026-12-26T14:59:59.999Z', '2026-12-26'],
    ['2026-12-26T15:00:00.000Z', '2026-12-27'],
    ['2026-12-31T15:00:00.000Z', '2027-01-01'],
  ])('%s는 KST %s다', (iso, expected) => {
    expect(kstDateOf(new Date(iso))).toBe(expected);
  });

  it('잘못된 시각을 거절한다', () => {
    expect(() => kstDateOf(new Date('invalid'))).toThrow();
  });
});
