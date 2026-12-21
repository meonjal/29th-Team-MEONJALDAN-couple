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

  it('말풍선이 이미 null일 때 dismissHighlight()는 동일 인스턴스를 반환한다', () => {
    const summary = HomeSummary.create({
      ...validProps,
      latestHighlight: null,
    });

    expect(summary.dismissHighlight()).toBe(summary);
  });

  it('HEART 타입 말풍선으로 홈 요약을 생성한다', () => {
    const summary = HomeSummary.create({
      ...validProps,
      latestHighlight: {
        type: 'HEART',
        message: '서준님이 마음을 보냈어요',
        ctaLabel: '나도 보내기',
        targetId: 'heart-1',
      },
    });

    expect(summary.latestHighlight?.type).toBe('HEART');
  });

  it('함께한 일수가 1 미만이거나 정수가 아니면 생성에 실패한다', () => {
    expect(() =>
      HomeSummary.create({ ...validProps, daysTogether: 0 }),
    ).toThrow('함께한 일수는 1 이상의 정수여야 합니다.');
    expect(() =>
      HomeSummary.create({ ...validProps, daysTogether: 1.5 }),
    ).toThrow('함께한 일수는 1 이상의 정수여야 합니다.');
  });

  it('미읽음 알림 수가 음수이거나 정수가 아니면 생성에 실패한다', () => {
    expect(() =>
      HomeSummary.create({ ...validProps, unreadNotificationCount: -1 }),
    ).toThrow('미읽음 알림 수는 0 이상의 정수여야 합니다.');
    expect(() =>
      HomeSummary.create({ ...validProps, unreadNotificationCount: 0.5 }),
    ).toThrow('미읽음 알림 수는 0 이상의 정수여야 합니다.');
  });

  it('커플 이름이 비어 있으면 생성에 실패한다', () => {
    expect(() => HomeSummary.create({ ...validProps, myName: '  ' })).toThrow(
      '커플 이름은 비어 있을 수 없습니다.',
    );
    expect(() =>
      HomeSummary.create({ ...validProps, partnerName: '   ' }),
    ).toThrow('커플 이름은 비어 있을 수 없습니다.');
  });

  it('캐릭터 에셋 키가 비어 있으면 생성에 실패한다', () => {
    expect(() =>
      HomeSummary.create({ ...validProps, myCharacterAssetKey: ' ' }),
    ).toThrow('캐릭터 에셋 키는 비어 있을 수 없습니다.');
    expect(() =>
      HomeSummary.create({ ...validProps, partnerCharacterAssetKey: '' }),
    ).toThrow('캐릭터 에셋 키는 비어 있을 수 없습니다.');
  });

  it('말풍선 항목 중 하나라도 비어 있으면 생성에 실패한다', () => {
    expect(() =>
      HomeSummary.create({
        ...validProps,
        latestHighlight: { ...validProps.latestHighlight, message: ' ' },
      }),
    ).toThrow('말풍선 소식 항목은 비어 있을 수 없습니다.');
    expect(() =>
      HomeSummary.create({
        ...validProps,
        latestHighlight: { ...validProps.latestHighlight, ctaLabel: '' },
      }),
    ).toThrow('말풍선 소식 항목은 비어 있을 수 없습니다.');
    expect(() =>
      HomeSummary.create({
        ...validProps,
        latestHighlight: { ...validProps.latestHighlight, targetId: '  ' },
      }),
    ).toThrow('말풍선 소식 항목은 비어 있을 수 없습니다.');
  });
});
