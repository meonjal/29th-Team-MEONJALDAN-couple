import type { emotions } from '../../../app/schema';
import { Emotion } from '../../domain/emotion';
import type { EmotionType } from '../../domain/emotion-type';

type EmotionRow = typeof emotions.$inferSelect;
type EmotionInsert = typeof emotions.$inferInsert;

export const EmotionMapper = {
  toDomain(row: EmotionRow): Emotion {
    return Emotion.reconstitute({
      id: row.id,
      coupleId: row.coupleId,
      senderId: row.senderId,
      receiverId: row.receiverId,
      type: row.type as EmotionType,
      replyToId: row.replyToId,
      createdAt: row.createdAt,
      readAt: row.readAt,
    });
  },

  toEntity(emotion: Emotion): EmotionInsert {
    return {
      id: emotion.id,
      coupleId: emotion.coupleId,
      senderId: emotion.senderId,
      receiverId: emotion.receiverId,
      type: emotion.type,
      replyToId: emotion.replyToId,
      createdAt: emotion.createdAt,
      readAt: emotion.readAt,
    };
  },
};
