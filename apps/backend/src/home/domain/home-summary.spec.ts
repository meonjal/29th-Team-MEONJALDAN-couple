import { HomeSummary } from './home-summary';

describe('HomeSummary 도메인', () => {
  const validProps = {
    myName: '지민',
    partnerName: '서준',
    daysTogether: 128,
    unreadNotificationCount: 2,
    myCharacterAssetKey: 'character_me',
    partnerCharacterAssetKey: 'character_partner',
    latestHighlight: {
      type: 'DIARY' as const,
      message: '서준님이 오늘의 일기를 남겼어요',
      ctaLabel: '읽기',
      targetId: 'diary-2026-12-20',
    },
  };

  it('유효한 입력으로 홈 요약을 생성한다', () => {
    const summary = HomeSummary.create(validProps);

    expect(summary.myName).toBe('지민');
    expect(summary.partnerName).toBe('서준');
    expect(summary.daysTogether).toBe(128);
    expect(summary.unreadNotificationCount).toBe(2);
    expect(summary.latestHighlight?.type).toBe('DIARY');
  });

  it('말풍선이 없는 홈 요약을 생성한다', () => {
    const summary = HomeSummary.create({
      ...validProps,
      latestHighlight: null,
    });

    expect(summary.latestHighlight).toBeNull();
  });

  it('말풍선 읽음 처리 시 latestHighlight가 null이 된다', () => {
    const summary = HomeSummary.create(validProps);
    const dismissed = summary.dismissHighlight();

    expect(dismissed.latestHighlight).toBeNull();
    expect(summary.latestHighlight).not.toBeNull();
  });

  it('함께한 일수가 1 미만이면 생성에 실패한다', () => {
    expect(() =>
      HomeSummary.create({ ...validProps, daysTogether: 0 }),
    ).toThrow();
  });

  it('미읽음 알림 수가 음수이면 생성에 실패한다', () => {
    expect(() =>
      HomeSummary.create({ ...validProps, unreadNotificationCount: -1 }),
    ).toThrow();
  });

  it('커플 이름이 비어 있으면 생성에 실패한다', () => {
    expect(() =>
      HomeSummary.create({ ...validProps, partnerName: '   ' }),
    ).toThrow();
  });
});
