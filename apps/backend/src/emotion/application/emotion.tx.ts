import { randomUUID } from 'node:crypto';
import { Injectable } from '@nestjs/common';
import { Transactional } from '@nestjs-cls/transactional';
import { Emotion } from '../domain/emotion';
import type { EmotionType } from '../domain/emotion-type';
import { EmotionNotFound } from './inbound/emotion.errors';
import { EmotionCommandPort } from './outbound/emotion-command.port';

@Injectable()
export class EmotionTx {
  constructor(private readonly commands: EmotionCommandPort) {}

  @Transactional()
  async send(params: {
    coupleId: string;
    senderId: string;
    receiverId: string;
    type: EmotionType;
    replyToId?: string;
    now: Date;
  }): Promise<Emotion> {
    if (params.replyToId) {
      const target = await this.commands.findByIdForReceiver(
        params.replyToId,
        params.coupleId,
        params.senderId,
      );
      if (!target) throw new EmotionNotFound();
      if (target.readAt === null) {
        await this.commands.updateReadAtIfUnread(target.id, params.now);
      }
    }

    const emotion = Emotion.create({
      id: randomUUID(),
      coupleId: params.coupleId,
      senderId: params.senderId,
      receiverId: params.receiverId,
      type: params.type,
      replyToId: params.replyToId ?? null,
      createdAt: params.now,
    });
    await this.commands.insert(emotion);
    return emotion;
  }

  @Transactional()
  async markRead(params: {
    emotionId: string;
    coupleId: string;
    receiverId: string;
    now: Date;
  }): Promise<Emotion> {
    const existing = await this.commands.findByIdForReceiver(
      params.emotionId,
      params.coupleId,
      params.receiverId,
    );
    if (!existing) throw new EmotionNotFound();
    if (existing.readAt !== null) return existing;
    const updated = await this.commands.updateReadAtIfUnread(
      existing.id,
      params.now,
    );
    if (!updated) {
      const reloaded = await this.commands.findByIdForReceiver(
        params.emotionId,
        params.coupleId,
        params.receiverId,
      );
      if (reloaded) return reloaded;
    }
    return existing.markRead(params.now);
  }
}
