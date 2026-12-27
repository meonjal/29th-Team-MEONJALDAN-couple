import type { EmotionType } from '../../../domain/emotion-type';

export interface EmotionItemDto {
  id: string;
  type: EmotionType;
  senderId: string;
  replyToId: string | null;
  createdAt: string;
  readAt: string | null;
}

export class GetLatestEmotionCommand {
  constructor(
    readonly userId: string,
    readonly now: Date = new Date(),
  ) {}
}

export interface GetLatestEmotionResult {
  latestReceived: EmotionItemDto | null;
  latestSent: EmotionItemDto | null;
}

export class SendEmotionCommand {
  constructor(
    readonly userId: string,
    readonly type: EmotionType,
    readonly replyToId?: string,
    readonly now: Date = new Date(),
  ) {}
}

export class ReadEmotionCommand {
  constructor(
    readonly userId: string,
    readonly emotionId: string,
    readonly now: Date = new Date(),
  ) {}
}
