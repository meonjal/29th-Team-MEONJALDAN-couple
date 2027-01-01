import { isUUID } from 'class-validator';
import { EMOTION_TYPES, type EmotionType } from '../../../domain/emotion-type';
import { InvalidEmotionInput } from '../emotion.errors';

function assertUuid(value: string, label: string): void {
  if (typeof value !== 'string' || !isUUID(value)) {
    throw new InvalidEmotionInput(`${label} UUID가 필요합니다.`);
  }
}

function assertValidDate(value: Date, label: string): void {
  if (!(value instanceof Date) || Number.isNaN(value.getTime())) {
    throw new InvalidEmotionInput(`${label}이 올바르지 않습니다.`);
  }
}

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
  ) {
    assertUuid(userId, '사용자');
    assertValidDate(now, '조회 시각');
  }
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
  ) {
    assertUuid(userId, '사용자');
    if (!EMOTION_TYPES.includes(type)) {
      throw new InvalidEmotionInput('지원하지 않는 감정 유형입니다.');
    }
    if (replyToId !== undefined) {
      assertUuid(replyToId, '답장 대상 감정');
    }
    assertValidDate(now, '전송 시각');
  }
}

export class ReadEmotionCommand {
  constructor(
    readonly userId: string,
    readonly emotionId: string,
    readonly now: Date = new Date(),
  ) {
    assertUuid(userId, '사용자');
    assertUuid(emotionId, '감정');
    assertValidDate(now, '읽음 시각');
  }
}
