import { InvalidEmotionInput } from '../emotion.errors';
import {
  GetLatestEmotionCommand,
  ReadEmotionCommand,
  SendEmotionCommand,
} from './emotion.dto';

const VALID_USER = '6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f';
const VALID_EMOTION = '11111111-1111-4111-8111-111111111111';

describe('Emotion commands', () => {
  it('유효한 UUID와 감정 유형·시각을 받는다', () => {
    const now = new Date('2026-12-27T00:00:00.000Z');
    expect(new GetLatestEmotionCommand(VALID_USER, now)).toMatchObject({
      userId: VALID_USER,
      now,
    });
    expect(
      new SendEmotionCommand(VALID_USER, 'LOVE', VALID_EMOTION, now),
    ).toMatchObject({
      userId: VALID_USER,
      type: 'LOVE',
      replyToId: VALID_EMOTION,
      now,
    });
    expect(
      new ReadEmotionCommand(VALID_USER, VALID_EMOTION, now),
    ).toMatchObject({
      userId: VALID_USER,
      emotionId: VALID_EMOTION,
      now,
    });
  });

  it('잘못된 UUID·시각·감정 유형은 InvalidEmotionInput을 던진다', () => {
    expect(() => new GetLatestEmotionCommand('bad-id')).toThrow(
      InvalidEmotionInput,
    );
    expect(
      () => new GetLatestEmotionCommand(VALID_USER, new Date('invalid')),
    ).toThrow(InvalidEmotionInput);
    expect(
      () => new SendEmotionCommand(VALID_USER, JSON.parse('"UNKNOWN"')),
    ).toThrow(InvalidEmotionInput);
    expect(
      () => new SendEmotionCommand(VALID_USER, 'LOVE', 'not-a-uuid'),
    ).toThrow(InvalidEmotionInput);
    expect(() => new ReadEmotionCommand(VALID_USER, 'not-a-uuid')).toThrow(
      InvalidEmotionInput,
    );
  });
});
