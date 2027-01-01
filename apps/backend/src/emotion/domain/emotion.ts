import { EMOTION_TYPES, type EmotionType } from './emotion-type';

export const EMOTION_EXPIRY_MS = 24 * 60 * 60 * 1000;

export class InvalidEmotion extends Error {}

export interface EmotionProps {
  id: string;
  coupleId: string;
  senderId: string;
  receiverId: string;
  type: EmotionType;
  replyToId: string | null;
  createdAt: Date;
  readAt: Date | null;
}

export class Emotion {
  private constructor(private readonly props: EmotionProps) {}

  static create(params: {
    id: string;
    coupleId: string;
    senderId: string;
    receiverId: string;
    type: EmotionType;
    replyToId?: string | null;
    createdAt: Date;
  }): Emotion {
    if (
      !params.id.trim() ||
      !params.coupleId.trim() ||
      !params.senderId.trim() ||
      !params.receiverId.trim()
    ) {
      throw new InvalidEmotion('감정 식별자와 사용자 정보가 필요합니다.');
    }
    if (params.senderId === params.receiverId) {
      throw new InvalidEmotion('자신에게는 감정을 보낼 수 없습니다.');
    }
    if (!EMOTION_TYPES.includes(params.type)) {
      throw new InvalidEmotion('지원하지 않는 감정 유형입니다.');
    }
    if (
      !(params.createdAt instanceof Date) ||
      Number.isNaN(params.createdAt.getTime())
    ) {
      throw new InvalidEmotion('생성 시각이 올바르지 않습니다.');
    }
    return new Emotion({
      id: params.id,
      coupleId: params.coupleId,
      senderId: params.senderId,
      receiverId: params.receiverId,
      type: params.type,
      replyToId: params.replyToId ?? null,
      createdAt: params.createdAt,
      readAt: null,
    });
  }

  static reconstitute(props: EmotionProps): Emotion {
    return new Emotion({ ...props });
  }

  get id(): string {
    return this.props.id;
  }

  get coupleId(): string {
    return this.props.coupleId;
  }

  get senderId(): string {
    return this.props.senderId;
  }

  get receiverId(): string {
    return this.props.receiverId;
  }

  get type(): EmotionType {
    return this.props.type;
  }

  get replyToId(): string | null {
    return this.props.replyToId;
  }

  get createdAt(): Date {
    return this.props.createdAt;
  }

  get readAt(): Date | null {
    return this.props.readAt;
  }

  isExpired(now: Date): boolean {
    return now.getTime() - this.props.createdAt.getTime() >= EMOTION_EXPIRY_MS;
  }

  markRead(now: Date): Emotion {
    if (this.props.readAt !== null) return this;
    return new Emotion({ ...this.props, readAt: now });
  }
}

export function emotionExpiryCutoff(now: Date): Date {
  return new Date(now.getTime() - EMOTION_EXPIRY_MS);
}
