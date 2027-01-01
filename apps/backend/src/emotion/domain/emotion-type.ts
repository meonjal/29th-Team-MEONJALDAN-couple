export const EMOTION_TYPES = ['LOVE', 'MISS_YOU', 'SORRY', 'UPSET'] as const;

export type EmotionType = (typeof EMOTION_TYPES)[number];
