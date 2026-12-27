import { Emotion, EMOTION_EXPIRY_MS } from '../domain/emotion';
import { EmotionService } from './emotion.service';
import { EmotionTx } from './emotion.tx';
import {
  EmotionCoupleNotFound,
  EmotionPartnerNotFound,
  EmotionUserNotFound,
  GetLatestEmotionCommand,
  ReadEmotionCommand,
  SendEmotionCommand,
} from './index';
import type { EmotionQueryPort } from './outbound/emotion-query.port';

jest.mock('@nestjs-cls/transactional', () => ({
  Transactional:
    () => (_target: unknown, _key: string, desc: PropertyDescriptor) =>
      desc,
}));

const COUPLE = '0b6f5a52-7c1e-4d3a-9a8b-1c2d3e4f5a6b';
const ME = '6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f';
const PARTNER = '7a2d3b5f-4c6e-4d8f-8a21-3b4c5d6e7f80';

function createMocks() {
  const queries: jest.Mocked<EmotionQueryPort> = {
    findMember: jest.fn(),
    findPartner: jest.fn(),
    findLatestReceived: jest.fn(),
    findLatestSent: jest.fn(),
  };
  const tx = new EmotionTx({
    findByIdForReceiver: jest.fn(),
    insert: jest.fn(),
    updateReadAtIfUnread: jest.fn(),
  });
  const sendSpy = jest.spyOn(tx, 'send');
  const markReadSpy = jest.spyOn(tx, 'markRead');
  return {
    queries,
    tx: { send: sendSpy, markRead: markReadSpy },
    service: new EmotionService(tx, queries),
  };
}

describe('EmotionService', () => {
  it('사용자가 없으면 EmotionUserNotFound, 커플이 없으면 EmotionCoupleNotFound', async () => {
    const { queries, service } = createMocks();
    queries.findMember.mockResolvedValueOnce(null);
    await expect(
      service.getLatest(new GetLatestEmotionCommand(ME)),
    ).rejects.toThrow(EmotionUserNotFound);

    queries.findMember.mockResolvedValueOnce({ coupleId: null });
    await expect(
      service.getLatest(new GetLatestEmotionCommand(ME)),
    ).rejects.toThrow(EmotionCoupleNotFound);
  });

  it('getLatest는 24시간 기준 시각으로 최신 수신·발신 감정을 조회한다', async () => {
    const { queries, service } = createMocks();
    const now = new Date('2026-12-27T12:00:00.000Z');
    queries.findMember.mockResolvedValue({ coupleId: COUPLE });
    queries.findLatestReceived.mockResolvedValue(null);
    queries.findLatestSent.mockResolvedValue(null);

    const result = await service.getLatest(
      new GetLatestEmotionCommand(ME, now),
    );

    expect(result).toEqual({ latestReceived: null, latestSent: null });
    expect(queries.findLatestReceived).toHaveBeenCalledWith(
      COUPLE,
      ME,
      new Date(now.getTime() - EMOTION_EXPIRY_MS),
    );
    expect(queries.findLatestSent).toHaveBeenCalledWith(COUPLE, ME);
  });

  it('send 시 상대방이 없으면 EmotionPartnerNotFound', async () => {
    const { queries, service } = createMocks();
    queries.findMember.mockResolvedValue({ coupleId: COUPLE });
    queries.findPartner.mockResolvedValue(null);

    await expect(
      service.send(new SendEmotionCommand(ME, 'LOVE')),
    ).rejects.toThrow(EmotionPartnerNotFound);
  });

  it('send 성공 시 DTO 형식으로 돌려준다', async () => {
    const { queries, tx, service } = createMocks();
    const now = new Date('2026-12-27T12:00:00.000Z');
    queries.findMember.mockResolvedValue({ coupleId: COUPLE });
    queries.findPartner.mockResolvedValue({ id: PARTNER });
    const created = Emotion.create({
      id: '11111111-1111-4111-8111-111111111111',
      coupleId: COUPLE,
      senderId: ME,
      receiverId: PARTNER,
      type: 'UPSET',
      createdAt: now,
    });
    tx.send.mockResolvedValue(created);

    const dto = await service.send(
      new SendEmotionCommand(ME, 'UPSET', undefined, now),
    );

    expect(dto).toEqual({
      id: created.id,
      type: 'UPSET',
      senderId: ME,
      replyToId: null,
      createdAt: now.toISOString(),
      readAt: null,
    });
  });

  it('markRead 성공 시 readAt이 ISO 문자열로 채워진 DTO를 돌려준다', async () => {
    const { queries, tx, service } = createMocks();
    const createdAt = new Date('2026-12-27T11:00:00.000Z');
    const readAt = new Date('2026-12-27T12:00:00.000Z');
    queries.findMember.mockResolvedValue({ coupleId: COUPLE });
    const emotion = Emotion.create({
      id: '11111111-1111-4111-8111-111111111111',
      coupleId: COUPLE,
      senderId: PARTNER,
      receiverId: ME,
      type: 'MISS_YOU',
      createdAt,
    }).markRead(readAt);
    tx.markRead.mockResolvedValue(emotion);

    const dto = await service.markRead(
      new ReadEmotionCommand(ME, emotion.id, readAt),
    );

    expect(dto.readAt).toBe(readAt.toISOString());
  });
});
