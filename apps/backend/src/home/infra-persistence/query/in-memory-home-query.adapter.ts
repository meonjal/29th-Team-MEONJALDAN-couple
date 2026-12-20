import { Injectable } from '@nestjs/common';
import { HomeQueryPort } from '../../application/outbound/home-query.port';
import { HomeSummary } from '../../domain/home-summary';

/**
 * DB 및 가입·커플 연결(6.1) 도입 전까지 홈 API 계약을 선고정하기 위한 임시 인메모리 어댑터.
 */
@Injectable()
export class InMemoryHomeQueryAdapter implements HomeQueryPort {
  async findCurrent(): Promise<HomeSummary> {
    return HomeSummary.create({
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
  }
}
