import type { Emotion } from '../../domain/emotion';

export abstract class EmotionCommandPort {
  abstract findByIdForReceiver(
    emotionId: string,
    coupleId: string,
    receiverId: string,
  ): Promise<Emotion | null>;

  abstract insert(emotion: Emotion): Promise<void>;

  abstract updateReadAtIfUnread(
    emotionId: string,
    readAt: Date,
  ): Promise<boolean>;
}
