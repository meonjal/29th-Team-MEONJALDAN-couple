import {
  Emotion,
  EMOTION_EXPIRY_MS,
  emotionExpiryCutoff,
  InvalidEmotion,
} from './emotion';

describe('Emotion', () => {
  const base = {
    id: '11111111-1111-4111-8111-111111111111',
    coupleId: '22222222-2222-4222-8222-222222222222',
    senderId: '33333333-3333-4333-8333-333333333333',
    receiverId: '44444444-4444-4444-8444-444444444444',
    type: 'LOVE' as const,
    createdAt: new Date('2026-12-27T00:00:00.000Z'),
  };

  it('생성 시 replyToId 기본값과 readAt은 null이다', () => {
    const emotion = Emotion.create(base);
    expect(emotion.replyToId).toBeNull();
    expect(emotion.readAt).toBeNull();
  });

  it('24시간 미만은 유효하고 24시간 이상 지나면 만료된다', () => {
    const emotion = Emotion.create(base);
    const justBefore = new Date(
      base.createdAt.getTime() + EMOTION_EXPIRY_MS - 1,
    );
    const exact = new Date(base.createdAt.getTime() + EMOTION_EXPIRY_MS);
    expect(emotion.isExpired(justBefore)).toBe(false);
    expect(emotion.isExpired(exact)).toBe(true);
    expect(emotionExpiryCutoff(exact).toISOString()).toBe(
      base.createdAt.toISOString(),
    );
  });

  it('markRead는 최초 호출에만 readAt을 설정하고 이후에는 멱등하게 유지한다', () => {
    const emotion = Emotion.create(base);
    const firstRead = new Date('2026-12-27T01:00:00.000Z');
    const secondRead = new Date('2026-12-27T02:00:00.000Z');
    const readOnce = emotion.markRead(firstRead);
    expect(readOnce.readAt).toEqual(firstRead);
    const readTwice = readOnce.markRead(secondRead);
    expect(readTwice).toBe(readOnce);
    expect(readTwice.readAt).toEqual(firstRead);
  });

  it('senderId와 receiverId가 같거나 필수 값이 비어 있으면 InvalidEmotion을 던진다', () => {
    expect(() =>
      Emotion.create({ ...base, receiverId: base.senderId }),
    ).toThrow(InvalidEmotion);
    expect(() => Emotion.create({ ...base, id: ' ' })).toThrow(InvalidEmotion);
    expect(() =>
      Emotion.create({ ...base, createdAt: new Date('invalid') }),
    ).toThrow(InvalidEmotion);
  });
});
