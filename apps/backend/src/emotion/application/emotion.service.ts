import { Injectable } from '@nestjs/common';
import { emotionExpiryCutoff, type Emotion } from '../domain/emotion';
import { EmotionTx } from './emotion.tx';
import {
  EmotionCoupleNotFound,
  EmotionPartnerNotFound,
  EmotionUserNotFound,
  type EmotionItemDto,
  type EmotionUseCase,
  type GetLatestEmotionCommand,
  type GetLatestEmotionResult,
  type ReadEmotionCommand,
  type SendEmotionCommand,
} from './index';
import { EmotionQueryPort } from './outbound/emotion-query.port';

function toItemDto(emotion: Emotion): EmotionItemDto {
  return {
    id: emotion.id,
    type: emotion.type,
    senderId: emotion.senderId,
    replyToId: emotion.replyToId,
    createdAt: emotion.createdAt.toISOString(),
    readAt: emotion.readAt ? emotion.readAt.toISOString() : null,
  };
}

@Injectable()
export class EmotionService implements EmotionUseCase {
  constructor(
    private readonly tx: EmotionTx,
    private readonly queries: EmotionQueryPort,
  ) {}

  async getLatest(
    command: GetLatestEmotionCommand,
  ): Promise<GetLatestEmotionResult> {
    const coupleId = await this.requireCoupleId(command.userId);
    const since = emotionExpiryCutoff(command.now);
    const [latestReceived, latestSent] = await Promise.all([
      this.queries.findLatestReceived(coupleId, command.userId, since),
      this.queries.findLatestSent(coupleId, command.userId),
    ]);
    return { latestReceived, latestSent };
  }

  async send(command: SendEmotionCommand): Promise<EmotionItemDto> {
    const coupleId = await this.requireCoupleId(command.userId);
    const partner = await this.queries.findPartner(coupleId, command.userId);
    if (!partner) throw new EmotionPartnerNotFound();
    const sent = await this.tx.send({
      coupleId,
      senderId: command.userId,
      receiverId: partner.id,
      type: command.type,
      replyToId: command.replyToId,
      now: command.now,
    });
    return toItemDto(sent);
  }

  async markRead(command: ReadEmotionCommand): Promise<EmotionItemDto> {
    const coupleId = await this.requireCoupleId(command.userId);
    const read = await this.tx.markRead({
      emotionId: command.emotionId,
      coupleId,
      receiverId: command.userId,
      now: command.now,
    });
    return toItemDto(read);
  }

  private async requireCoupleId(userId: string): Promise<string> {
    const member = await this.queries.findMember(userId);
    if (!member) throw new EmotionUserNotFound();
    if (!member.coupleId) throw new EmotionCoupleNotFound();
    return member.coupleId;
  }
}
