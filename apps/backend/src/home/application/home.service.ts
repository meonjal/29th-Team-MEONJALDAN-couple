import { Injectable } from '@nestjs/common';
import type { GetHomeResult, HomeUseCase } from './index';
import { HomeQueryPort } from './outbound/home-query.port';

@Injectable()
export class HomeService implements HomeUseCase {
  constructor(private readonly queries: HomeQueryPort) {}

  async get(): Promise<GetHomeResult> {
    const summary = await this.queries.findCurrent();
    return {
      myName: summary.myName,
      partnerName: summary.partnerName,
      daysTogether: summary.daysTogether,
      unreadNotificationCount: summary.unreadNotificationCount,
      myCharacterAssetKey: summary.myCharacterAssetKey,
      partnerCharacterAssetKey: summary.partnerCharacterAssetKey,
      latestHighlight: summary.latestHighlight
        ? { ...summary.latestHighlight }
        : null,
    };
  }
}
