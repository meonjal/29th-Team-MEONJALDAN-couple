import { Emotion } from '../domain/emotion';
import { EmotionTx } from './emotion.tx';
import { EmotionNotFound } from './inbound/emotion.errors';
import type { EmotionCommandPort } from './outbound/emotion-command.port';

jest.mock('@nestjs-cls/transactional', () => ({
  Transactional:
    () => (_target: unknown, _key: string, desc: PropertyDescriptor) =>
      desc,
}));

const COUPLE = '0b6f5a52-7c1e-4d3a-9a8b-1c2d3e4f5a6b';
const ME = '6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f';
const PARTNER = '7a2d3b5f-4c6e-4d8f-8a21-3b4c5d6e7f80';
const ORIGINAL_ID = '11111111-1111-4111-8111-111111111111';

function createFakeCommands(): jest.Mocked<EmotionCommandPort> {
  return {
    findByIdForReceiver: jest.fn(),
    insert: jest.fn(),
    updateReadAtIfUnread: jest.fn().mockResolvedValue(true),
  };
}

describe('EmotionTx', () => {
  it('새 감정을 전송하면 insert만 호출하고 읽음 처리는 하지 않는다', async () => {
    const commands = createFakeCommands();
    const tx = new EmotionTx(commands);
    const now = new Date('2026-12-27T10:00:00.000Z');

    const sent = await tx.send({
      coupleId: COUPLE,
      senderId: ME,
      receiverId: PARTNER,
      type: 'LOVE',
      now,
    });

    expect(sent.type).toBe('LOVE');
    expect(sent.replyToId).toBeNull();
    expect(sent.readAt).toBeNull();
    expect(commands.insert).toHaveBeenCalledWith(sent);
    expect(commands.updateReadAtIfUnread).not.toHaveBeenCalled();
  });

  it('replyToId가 있으면 원본 수신 감정을 읽음 처리하고 답장을 저장한다', async () => {
    const commands = createFakeCommands();
    const original = Emotion.create({
      id: ORIGINAL_ID,
      coupleId: COUPLE,
      senderId: PARTNER,
      receiverId: ME,
      type: 'MISS_YOU',
      createdAt: new Date('2026-12-27T09:00:00.000Z'),
    });
    commands.findByIdForReceiver.mockResolvedValue(original);
    const tx = new EmotionTx(commands);
    const now = new Date('2026-12-27T10:00:00.000Z');

    const reply = await tx.send({
      coupleId: COUPLE,
      senderId: ME,
      receiverId: PARTNER,
      type: 'MISS_YOU',
      replyToId: ORIGINAL_ID,
      now,
    });

    expect(reply.replyToId).toBe(ORIGINAL_ID);
    expect(commands.updateReadAtIfUnread).toHaveBeenCalledWith(
      ORIGINAL_ID,
      now,
    );
    expect(commands.insert).toHaveBeenCalledWith(reply);
  });

  it('이미 읽힌 원본 감정에 replyToId로 답장할 때는 updateReadAtIfUnread를 건너뛴다', async () => {
    const commands = createFakeCommands();
    const alreadyRead = Emotion.create({
      id: ORIGINAL_ID,
      coupleId: COUPLE,
      senderId: PARTNER,
      receiverId: ME,
      type: 'MISS_YOU',
      createdAt: new Date('2026-12-27T09:00:00.000Z'),
    }).markRead(new Date('2026-12-27T09:30:00.000Z'));
    commands.findByIdForReceiver.mockResolvedValue(alreadyRead);
    const tx = new EmotionTx(commands);
    const now = new Date('2026-12-27T10:00:00.000Z');

    const reply = await tx.send({
      coupleId: COUPLE,
      senderId: ME,
      receiverId: PARTNER,
      type: 'LOVE',
      replyToId: ORIGINAL_ID,
      now,
    });

    expect(reply.replyToId).toBe(ORIGINAL_ID);
    expect(commands.updateReadAtIfUnread).not.toHaveBeenCalled();
    expect(commands.insert).toHaveBeenCalledWith(reply);
  });

  it('replyToId 대상이 없거나 내 수신 감정이 아니면 EmotionNotFound', async () => {
    const commands = createFakeCommands();
    commands.findByIdForReceiver.mockResolvedValue(null);
    const tx = new EmotionTx(commands);

    await expect(
      tx.send({
        coupleId: COUPLE,
        senderId: ME,
        receiverId: PARTNER,
        type: 'LOVE',
        replyToId: ORIGINAL_ID,
        now: new Date(),
      }),
    ).rejects.toThrow(EmotionNotFound);
    expect(commands.insert).not.toHaveBeenCalled();
  });

  it('markRead는 미읽음 감정을 읽음 처리하고 이미 읽은 감정은 멱등하게 유지한다', async () => {
    const commands = createFakeCommands();
    const unread = Emotion.create({
      id: ORIGINAL_ID,
      coupleId: COUPLE,
      senderId: PARTNER,
      receiverId: ME,
      type: 'SORRY',
      createdAt: new Date('2026-12-27T09:00:00.000Z'),
    });
    commands.findByIdForReceiver.mockResolvedValueOnce(unread);
    const tx = new EmotionTx(commands);
    const firstNow = new Date('2026-12-27T10:00:00.000Z');

    const readOnce = await tx.markRead({
      emotionId: ORIGINAL_ID,
      coupleId: COUPLE,
      receiverId: ME,
      now: firstNow,
    });
    expect(readOnce.readAt).toEqual(firstNow);
    expect(commands.updateReadAtIfUnread).toHaveBeenCalledTimes(1);

    commands.findByIdForReceiver.mockResolvedValueOnce(readOnce);
    const secondNow = new Date('2026-12-27T11:00:00.000Z');
    const readTwice = await tx.markRead({
      emotionId: ORIGINAL_ID,
      coupleId: COUPLE,
      receiverId: ME,
      now: secondNow,
    });
    expect(readTwice.readAt).toEqual(firstNow);
    expect(commands.updateReadAtIfUnread).toHaveBeenCalledTimes(1);
  });

  it('markRead 동시 요청으로 0행이 갱신되면 DB의 기존 readAt을 다시 읽어 반환한다', async () => {
    const commands = createFakeCommands();
    const unread = Emotion.create({
      id: ORIGINAL_ID,
      coupleId: COUPLE,
      senderId: PARTNER,
      receiverId: ME,
      type: 'SORRY',
      createdAt: new Date('2026-12-27T09:00:00.000Z'),
    });
    const concurrentReadAt = new Date('2026-12-27T09:59:59.000Z');
    const alreadyReadInDb = unread.markRead(concurrentReadAt);
    commands.findByIdForReceiver
      .mockResolvedValueOnce(unread)
      .mockResolvedValueOnce(alreadyReadInDb);
    commands.updateReadAtIfUnread.mockResolvedValueOnce(false);
    const tx = new EmotionTx(commands);

    const result = await tx.markRead({
      emotionId: ORIGINAL_ID,
      coupleId: COUPLE,
      receiverId: ME,
      now: new Date('2026-12-27T10:00:00.000Z'),
    });

    expect(result.readAt).toEqual(concurrentReadAt);
    expect(commands.findByIdForReceiver).toHaveBeenCalledTimes(2);
  });

  it('markRead 대상이 없으면 EmotionNotFound', async () => {
    const commands = createFakeCommands();
    commands.findByIdForReceiver.mockResolvedValue(null);
    const tx = new EmotionTx(commands);

    await expect(
      tx.markRead({
        emotionId: ORIGINAL_ID,
        coupleId: COUPLE,
        receiverId: ME,
        now: new Date(),
      }),
    ).rejects.toThrow(EmotionNotFound);
  });
});
