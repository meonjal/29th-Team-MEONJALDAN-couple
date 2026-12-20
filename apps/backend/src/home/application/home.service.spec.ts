import { Test } from '@nestjs/testing';
import { HomeSummary } from '../domain/home-summary';
import { HomeUseCase } from './index';
import { HomeService } from './home.service';
import { HomeQueryPort } from './outbound/home-query.port';

describe('HomeService 조회', () => {
  async function createService(queries: HomeQueryPort) {
    const module = await Test.createTestingModule({
      providers: [
        { provide: HomeUseCase, useClass: HomeService },
        { provide: HomeQueryPort, useValue: queries },
      ],
    }).compile();
    return module.get(HomeUseCase);
  }

  it('말풍선이 있는 홈 요약을 반환한다', async () => {
    const summary = HomeSummary.create({
      myName: '지민',
      partnerName: '서준',
      daysTogether: 128,
      unreadNotificationCount: 2,
      myCharacterAssetKey: 'character_me',
      partnerCharacterAssetKey: 'character_partner',
      latestHighlight: {
        type: 'DIARY',
        message: '서준님이 오늘의 일기를 남겼어요',
        ctaLabel: '읽기',
        targetId: 'diary-2026-12-20',
      },
    });
    const service = await createService({ findCurrent: async () => summary });

    const result = await service.get();

    expect(result).toEqual({
      myName: '지민',
      partnerName: '서준',
      daysTogether: 128,
      unreadNotificationCount: 2,
      myCharacterAssetKey: 'character_me',
      partnerCharacterAssetKey: 'character_partner',
      latestHighlight: {
        type: 'DIARY',
        message: '서준님이 오늘의 일기를 남겼어요',
        ctaLabel: '읽기',
        targetId: 'diary-2026-12-20',
      },
    });
  });

  it('말풍선이 없는 홈 요약을 반환한다', async () => {
    const summary = HomeSummary.create({
      myName: '지민',
      partnerName: '서준',
      daysTogether: 128,
      unreadNotificationCount: 0,
      myCharacterAssetKey: 'character_me',
      partnerCharacterAssetKey: 'character_partner',
      latestHighlight: null,
    });
    const service = await createService({ findCurrent: async () => summary });

    const result = await service.get();

    expect(result.unreadNotificationCount).toBe(0);
    expect(result.latestHighlight).toBeNull();
  });

  it('조회 장애는 그대로 전파한다', async () => {
    const failure = new Error('홈 조회 실패');
    const service = await createService({
      findCurrent: async () => {
        throw failure;
      },
    });

    await expect(service.get()).rejects.toBe(failure);
  });
});
