const KST_OFFSET_MS = 9 * 60 * 60 * 1000;

/** 출제 날짜는 KST 자정 기준이다. 시각을 `YYYY-MM-DD`(KST)로 바꾼다. */
export function kstDateOf(now: Date): string {
  if (Number.isNaN(now.getTime())) throw new Error('올바른 시각이 필요합니다.');
  return new Date(now.getTime() + KST_OFFSET_MS).toISOString().slice(0, 10);
}
