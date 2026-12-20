import type { HomeHighlightType } from '../../../domain/home-summary';

export type HomeHighlightResult = {
  type: HomeHighlightType;
  message: string;
  ctaLabel: string;
  targetId: string;
};

export type GetHomeResult = {
  myName: string;
  partnerName: string;
  daysTogether: number;
  unreadNotificationCount: number;
  myCharacterAssetKey: string;
  partnerCharacterAssetKey: string;
  latestHighlight: HomeHighlightResult | null;
};
