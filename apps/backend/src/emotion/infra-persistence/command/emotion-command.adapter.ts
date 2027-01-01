import { Injectable } from '@nestjs/common';
import { TransactionHost } from '@nestjs-cls/transactional';
import { and, eq, isNull } from 'drizzle-orm';
import type { WriteAdapter } from '../../../app/persistence.module';
import { emotions } from '../../../app/schema';
import type { EmotionCommandPort } from '../../application/outbound/emotion-command.port';
import type { Emotion } from '../../domain/emotion';
import { EmotionMapper } from './emotion.mapper';

@Injectable()
export class EmotionCommandAdapter implements EmotionCommandPort {
  constructor(private readonly host: TransactionHost<WriteAdapter>) {}

  async findByIdForReceiver(
    emotionId: string,
    coupleId: string,
    receiverId: string,
  ): Promise<Emotion | null> {
    const [row] = await this.host.tx
      .select()
      .from(emotions)
      .where(
        and(
          eq(emotions.id, emotionId),
          eq(emotions.coupleId, coupleId),
          eq(emotions.receiverId, receiverId),
        ),
      );
    return row ? EmotionMapper.toDomain(row) : null;
  }

  async insert(emotion: Emotion): Promise<void> {
    await this.host.tx.insert(emotions).values(EmotionMapper.toEntity(emotion));
  }

  async updateReadAtIfUnread(
    emotionId: string,
    readAt: Date,
  ): Promise<boolean> {
    const updated = await this.host.tx
      .update(emotions)
      .set({ readAt })
      .where(and(eq(emotions.id, emotionId), isNull(emotions.readAt)))
      .returning({ id: emotions.id });
    return updated.length > 0;
  }
}
