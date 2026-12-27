import { Injectable } from '@nestjs/common';
import { and, desc, eq, gt, ne } from 'drizzle-orm';
import { Database } from '../../../app/persistence.module';
import { emotions, users } from '../../../app/schema';
import type { EmotionItemDto } from '../../application/inbound/dto/emotion.dto';
import type {
  EmotionMember,
  EmotionPartner,
  EmotionQueryPort,
} from '../../application/outbound/emotion-query.port';
import type { EmotionType } from '../../domain/emotion-type';

function toItemDto(row: typeof emotions.$inferSelect): EmotionItemDto {
  return {
    id: row.id,
    type: row.type as EmotionType,
    senderId: row.senderId,
    replyToId: row.replyToId,
    createdAt: row.createdAt.toISOString(),
    readAt: row.readAt ? row.readAt.toISOString() : null,
  };
}

@Injectable()
export class EmotionQueryAdapter implements EmotionQueryPort {
  constructor(private readonly db: Database) {}

  async findMember(userId: string): Promise<EmotionMember | null> {
    const [row] = await this.db.client
      .select({ coupleId: users.coupleId })
      .from(users)
      .where(eq(users.id, userId));
    return row ?? null;
  }

  async findPartner(
    coupleId: string,
    userId: string,
  ): Promise<EmotionPartner | null> {
    const [row] = await this.db.client
      .select({ id: users.id })
      .from(users)
      .where(and(eq(users.coupleId, coupleId), ne(users.id, userId)))
      .limit(1);
    return row ?? null;
  }

  async findLatestReceived(
    coupleId: string,
    receiverId: string,
    since: Date,
  ): Promise<EmotionItemDto | null> {
    const [row] = await this.db.client
      .select()
      .from(emotions)
      .where(
        and(
          eq(emotions.coupleId, coupleId),
          eq(emotions.receiverId, receiverId),
          gt(emotions.createdAt, since),
        ),
      )
      .orderBy(desc(emotions.createdAt))
      .limit(1);
    return row ? toItemDto(row) : null;
  }

  async findLatestSent(
    coupleId: string,
    senderId: string,
  ): Promise<EmotionItemDto | null> {
    const [row] = await this.db.client
      .select()
      .from(emotions)
      .where(
        and(eq(emotions.coupleId, coupleId), eq(emotions.senderId, senderId)),
      )
      .orderBy(desc(emotions.createdAt))
      .limit(1);
    return row ? toItemDto(row) : null;
  }
}
