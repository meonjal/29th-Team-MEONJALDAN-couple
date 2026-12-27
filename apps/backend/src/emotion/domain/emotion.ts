import type { EmotionType } from './emotion-type';

export const EMOTION_EXPIRY_MS = 24 * 60 * 60 * 1000;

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
