import type { INestApplication } from '@nestjs/common';
import {
  PostgreSqlContainer,
  type StartedPostgreSqlContainer,
} from '@testcontainers/postgresql';
import request from 'supertest';
import { createApp } from '../src/app/create-app';
import { Database } from '../src/app/persistence.module';
import { userApi } from '../src/app/user-api.module';
import {
  EmotionUseCase,
  GetLatestEmotionCommand,
} from '../src/emotion/application';
import { postgresEnv, testDatabase } from './test-database';

const COUPLE = '0b6f5a52-7c1e-4d3a-9a8b-1c2d3e4f5a6b';
const OTHER_COUPLE = '2d817c74-9e30-4f5c-bcad-3e4f5a6b7c8d';
const HALF_COUPLE = '1c706b63-8d2f-4e4b-ab9c-2d3e4f5a6b7c';
const ME = '6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f';
const PARTNER = '7a2d3b5f-4c6e-4d8f-8a21-3b4c5d6e7f80';
const OTHER_ME = 'ab617f93-80a2-41c3-ae65-7f8091a2b3c4';
const OTHER_PARTNER = 'bc7280a4-91b3-42d4-bf76-8091a2b3c4d5';
const SOLO = '8b3e4c60-5d7f-4e90-9b32-4c5d6e7f8091';
const ALONE_IN_COUPLE = '9d506e82-7f91-40b2-9d54-6e7f8091a2b3';
const STRANGER = '9c4f5d71-6e80-4fa1-8c43-5d6e7f8091a2';
const MISSING_EMOTION = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

describe('/api/emotions', () => {
  let app: INestApplication;
  let postgres: StartedPostgreSqlContainer;
  let db: ReturnType<typeof testDatabase>;
  const original = process.env;

  beforeAll(async () => {
    postgres = await new PostgreSqlContainer('postgres:17-alpine').start();
    process.env = { ...original, ...postgresEnv(postgres) };
    app = await createApp(userApi(), { logger: false });
    await app.init();
    db = testDatabase(app.get(Database));
    await db.migrate();
    await db.query('INSERT INTO couples (id) VALUES ($1), ($2), ($3)', [
      COUPLE,
      HALF_COUPLE,
      OTHER_COUPLE,
    ]);
    await db.query(
      `INSERT INTO users (id, couple_id, name) VALUES
         ($1, $5, '민수'),
         ($2, $5, '수지'),
         ($3, NULL, '혼자'),
         ($4, $6, '상대없음'),
         ($7, $9, '타커플1'),
         ($8, $9, '타커플2')`,
      [
        ME,
        PARTNER,
        SOLO,
        ALONE_IN_COUPLE,
        COUPLE,
        HALF_COUPLE,
        OTHER_ME,
        OTHER_PARTNER,
        OTHER_COUPLE,
      ],
    );
  }, 120000);

  afterAll(async () => {
    process.env = original;
    await app?.close();
    await postgres?.stop();
  }, 30000);

  beforeEach(async () => {
    await db.query('DELETE FROM emotions');
  });

  it('헤더가 없거나 UUID가 아니면 400 USER_ID_REQUIRED', async () => {
    const http = request(app.getHttpServer());
    for (const header of [undefined, 'bad-id']) {
      const req = http.get('/api/emotions/latest');
      const res = await (header ? req.set('X-User-Id', header) : req).expect(
        400,
      );
      expect(res.body.error.code).toBe('USER_ID_REQUIRED');
    }
  });

  it('없는 사용자·커플 없음·상대 없음·감정 없음을 404 코드로 구분한다', async () => {
    const http = request(app.getHttpServer());
    const userRes = await http
      .get('/api/emotions/latest')
      .set('X-User-Id', STRANGER)
      .expect(404);
    expect(userRes.body.error.code).toBe('USER_NOT_FOUND');

    const coupleRes = await http
      .get('/api/emotions/latest')
      .set('X-User-Id', SOLO)
      .expect(404);
    expect(coupleRes.body.error.code).toBe('COUPLE_NOT_FOUND');

    const partnerRes = await http
      .post('/api/emotions')
      .set('X-User-Id', ALONE_IN_COUPLE)
      .send({ type: 'LOVE' })
      .expect(404);
    expect(partnerRes.body.error.code).toBe('PARTNER_NOT_FOUND');

    const missingRead = await http
      .post(`/api/emotions/${MISSING_EMOTION}/read`)
      .set('X-User-Id', ME)
      .expect(404);
    expect(missingRead.body.error.code).toBe('EMOTION_NOT_FOUND');
  });

  it('본인 발신 감정과 타 커플 감정의 replyToId·읽음 처리를 404 EMOTION_NOT_FOUND로 차단한다', async () => {
    const http = request(app.getHttpServer());
    const mySent = await http
      .post('/api/emotions')
      .set('X-User-Id', ME)
      .send({ type: 'LOVE' })
      .expect(201);
    const mySentId = mySent.body.data.id as string;

    const otherSent = await http
      .post('/api/emotions')
      .set('X-User-Id', OTHER_ME)
      .send({ type: 'SORRY' })
      .expect(201);
    const otherSentId = otherSent.body.data.id as string;

    for (const targetId of [mySentId, otherSentId]) {
      const replyRes = await http
        .post('/api/emotions')
        .set('X-User-Id', ME)
        .send({ type: 'MISS_YOU', replyToId: targetId })
        .expect(404);
      expect(replyRes.body.error.code).toBe('EMOTION_NOT_FOUND');

      const readRes = await http
        .post(`/api/emotions/${targetId}/read`)
        .set('X-User-Id', ME)
        .expect(404);
      expect(readRes.body.error.code).toBe('EMOTION_NOT_FOUND');
    }
  });

  it('잘못된 감정 유형이나 UUID 입력은 400 VALIDATION_FAILED를 반환한다', async () => {
    const http = request(app.getHttpServer());

    const badType = await http
      .post('/api/emotions')
      .set('X-User-Id', ME)
      .send({ type: 'INVALID' })
      .expect(400);
    expect(badType.body.error.code).toBe('VALIDATION_FAILED');

    const badReplyId = await http
      .post('/api/emotions')
      .set('X-User-Id', ME)
      .send({ type: 'LOVE', replyToId: 'not-a-uuid' })
      .expect(400);
    expect(badReplyId.body.error.code).toBe('VALIDATION_FAILED');

    const badReadParam = await http
      .post('/api/emotions/not-a-uuid/read')
      .set('X-User-Id', ME)
      .expect(400);
    expect(badReadParam.body.error.code).toBe('VALIDATION_FAILED');
  });

  it('마음 보내기 → 상대 최신 조회 → 답장 시 원본 읽음 처리가 동작한다', async () => {
    const http = request(app.getHttpServer());
    const sent = await http
      .post('/api/emotions')
      .set('X-User-Id', PARTNER)
      .send({ type: 'MISS_YOU' })
      .expect(201);
    const originalId = sent.body.data.id as string;
    expect(sent.body.data).toMatchObject({
      type: 'MISS_YOU',
      senderId: PARTNER,
      replyToId: null,
      readAt: null,
    });

    const latestBefore = await http
      .get('/api/emotions/latest')
      .set('X-User-Id', ME)
      .expect(200);
    expect(latestBefore.body.data.latestReceived).toMatchObject({
      id: originalId,
      type: 'MISS_YOU',
      readAt: null,
    });
    expect(latestBefore.body.data.latestSent).toBeNull();

    const reply = await http
      .post('/api/emotions')
      .set('X-User-Id', ME)
      .send({ type: 'MISS_YOU', replyToId: originalId })
      .expect(201);
    expect(reply.body.data).toMatchObject({
      type: 'MISS_YOU',
      senderId: ME,
      replyToId: originalId,
    });

    const latestAfter = await http
      .get('/api/emotions/latest')
      .set('X-User-Id', ME)
      .expect(200);
    expect(latestAfter.body.data.latestReceived.readAt).not.toBeNull();
    expect(latestAfter.body.data.latestSent.id).toBe(reply.body.data.id);
  });

  it('POST /:id/read는 최초 호출에서 readAt을 기록하고 재호출 시 멱등하다', async () => {
    const http = request(app.getHttpServer());
    const sent = await http
      .post('/api/emotions')
      .set('X-User-Id', PARTNER)
      .send({ type: 'LOVE' })
      .expect(201);
    const emotionId = sent.body.data.id as string;

    const first = await http
      .post(`/api/emotions/${emotionId}/read`)
      .set('X-User-Id', ME)
      .expect(200);
    expect(first.body.data.readAt).not.toBeNull();

    const second = await http
      .post(`/api/emotions/${emotionId}/read`)
      .set('X-User-Id', ME)
      .expect(200);
    expect(second.body.data.readAt).toBe(first.body.data.readAt);
  });

  it('24시간이 지난 수신 감정은 latestReceived에서 제외된다', async () => {
    const oldTime = new Date('2026-12-25T00:00:00.000Z');
    await db.query(
      `INSERT INTO emotions (id, couple_id, sender_id, receiver_id, type, created_at)
       VALUES ($1, $2, $3, $4, 'SORRY', $5)`,
      [MISSING_EMOTION, COUPLE, PARTNER, ME, oldTime.toISOString()],
    );

    const useCase = app.get(EmotionUseCase);
    const within = await useCase.getLatest(
      new GetLatestEmotionCommand(ME, new Date('2026-12-25T23:59:59.000Z')),
    );
    expect(within.latestReceived?.id).toBe(MISSING_EMOTION);

    const expired = await useCase.getLatest(
      new GetLatestEmotionCommand(ME, new Date('2026-12-26T00:00:00.000Z')),
    );
    expect(expired.latestReceived).toBeNull();
  });
});
