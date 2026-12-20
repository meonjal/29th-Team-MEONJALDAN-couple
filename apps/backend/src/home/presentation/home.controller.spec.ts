import { Test } from '@nestjs/testing';
import { HomeUseCase } from '../application';
import { HomeController } from './home.controller';

describe('HomeController', () => {
  it('홈 요약을 data로 감싸 반환한다', async () => {
    const expected = {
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
    const module = await Test.createTestingModule({
      controllers: [HomeController],
      providers: [
        {
          provide: HomeUseCase,
          useValue: { get: async () => expected },
        },
      ],
    }).compile();

    const controller = module.get(HomeController);
    await expect(controller.getHome()).resolves.toEqual({ data: expected });
  });
});
