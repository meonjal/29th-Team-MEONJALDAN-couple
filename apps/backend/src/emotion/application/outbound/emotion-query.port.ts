import type { EmotionItemDto } from '../inbound/dto/emotion.dto';

export interface EmotionMember {
  coupleId: string | null;
}

export interface EmotionPartner {
  id: string;
}

export abstract class EmotionQueryPort {
  abstract findMember(userId: string): Promise<EmotionMember | null>;
  abstract findPartner(
    coupleId: string,
    userId: string,
  ): Promise<EmotionPartner | null>;
  abstract findLatestReceived(
    coupleId: string,
    receiverId: string,
    since: Date,
  ): Promise<EmotionItemDto | null>;
  abstract findLatestSent(
    coupleId: string,
    senderId: string,
  ): Promise<EmotionItemDto | null>;
}
