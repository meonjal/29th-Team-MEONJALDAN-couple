import { userApi } from '../src/app/user-api.module';
import type { INestApplication } from '@nestjs/common';
import {
  PostgreSqlContainer,
  type StartedPostgreSqlContainer,
} from '@testcontainers/postgresql';
import request from 'supertest';
import { Database } from '../src/app/persistence.module';
import { createApp } from '../src/app/create-app';
import {
  GetTodayQuestionCommand,
  QuestionNotAvailable,
  QuestionUseCase,
} from '../src/question/application';
import { postgresEnv, testDatabase } from './test-database';

const COUPLE = '0b6f5a52-7c1e-4d3a-9a8b-1c2d3e4f5a6b';
const ME = '6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f';
const PARTNER = '7a2d3b5f-4c6e-4d8f-8a21-3b4c5d6e7f80';
const SOLO = '8b3e4c60-5d7f-4e90-9b32-4c5d6e7f8091';
const STRANGER = '9c4f5d71-6e80-4fa1-8c43-5d6e7f8091a2';

describe('/api/questions/today', () => {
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
    await db.query('INSERT INTO couples (id) VALUES ($1)', [COUPLE]);
    await db.query(
      `INSERT INTO users (id, couple_id, name) VALUES
         ($1, $4, '민수'), ($2, $4, '수지'), ($3, NULL, '혼자')`,
      [ME, PARTNER, SOLO, COUPLE],
    );
    await db.query(
      `INSERT INTO questions (id, seq, content) VALUES
         (gen_random_uuid(), 1, '첫 질문'),
         (gen_random_uuid(), 2, '두 번째 질문'),
         (gen_random_uuid(), 4, '네 번째 질문')`,
    );
  }, 120000);

  afterAll(async () => {
    process.env = original;
    await app?.close();
    await postgres?.stop();
  }, 30000);

  const at = (iso: string, userId = ME) =>
    app
      .get(QuestionUseCase)
      .getToday(new GetTodayQuestionCommand(userId, new Date(iso)));

  it('헤더가 없거나 UUID가 아니면 400 USER_ID_REQUIRED', async () => {
    const http = request(app.getHttpServer());
    for (const header of [undefined, 'user-1']) {
      const req = http.get('/api/questions/today');
      const res = await (header ? req.set('X-User-Id', header) : req).expect(
        400,
      );
      expect(res.body.error.code).toBe('USER_ID_REQUIRED');
    }
  });

  it('없는 사용자와 커플 없는 사용자를 404로 구분한다', async () => {
    const http = request(app.getHttpServer());
    const missing = await http
      .get('/api/questions/today')
      .set('X-User-Id', STRANGER)
      .expect(404);
    expect(missing.body.error.code).toBe('USER_NOT_FOUND');
    const solo = await http
      .get('/api/questions/today')
      .set('X-User-Id', SOLO)
      .expect(404);
    expect(solo.body.error.code).toBe('COUPLE_NOT_FOUND');
  });

  it('동시 요청에도 오늘 질문은 한 번만 배정되고 같은 번호를 돌려준다', async () => {
    const http = request(app.getHttpServer());
    const responses = await Promise.all(
      [ME, PARTNER, ME, PARTNER].map((id) =>
        http.get('/api/questions/today').set('X-User-Id', id).expect(200),
      ),
    );
    const numbers = new Set(responses.map((r) => r.body.data.number));
    expect(numbers.size).toBe(1);
    const rows = await db.query(
      'SELECT count(*)::int AS n FROM couple_questions WHERE couple_id = $1',
      [COUPLE],
    );
    expect(rows).toEqual([{ n: 1 }]);
  });

  it('내 답변과 상대 답변 여부를 사용자 기준으로 돌려준다', async () => {
    const http = request(app.getHttpServer());
    const [{ id }] = await db.query(
      'SELECT id FROM couple_questions WHERE couple_id = $1',
      [COUPLE],
    );
    await db.query(
      'INSERT INTO question_answers (couple_question_id, user_id) VALUES ($1, $2)',
      [id, PARTNER],
    );
    const mine = await http
      .get('/api/questions/today')
      .set('X-User-Id', ME)
      .expect(200);
    expect(mine.body.data).toMatchObject({
      myAnswered: false,
      partnerAnswered: true,
    });
    const theirs = await http
      .get('/api/questions/today')
      .set('X-User-Id', PARTNER)
      .expect(200);
    expect(theirs.body.data).toMatchObject({
      myAnswered: true,
      partnerAnswered: false,
    });
  });

  it('같은 KST 날짜에는 같은 번호, 다음 날에는 번호+1과 다음 순서 질문', async () => {
    await db.query('DELETE FROM question_answers');
    await db.query('DELETE FROM couple_questions');
    const first = await at('2030-01-01T15:00:00Z'); // KST 01-02 00:00
    const sameDay = await at('2030-01-02T14:59:59Z', PARTNER); // KST 01-02 23:59
    expect(sameDay).toMatchObject({
      number: first.number,
      content: first.content,
    });
    const nextDay = await at('2030-01-02T15:00:00Z');
    expect(nextDay).toMatchObject({ number: 2, content: '두 번째 질문' });
    const skipped = await at('2030-01-05T00:00:00Z');
    expect(skipped).toMatchObject({ number: 3, content: '네 번째 질문' });
  });

  it('남은 질문이 없으면 404 QUESTION_NOT_AVAILABLE', async () => {
    await expect(at('2030-01-06T00:00:00Z')).rejects.toThrow(
      QuestionNotAvailable,
    );
    // HTTP 경로는 실제 오늘 날짜를 쓰므로, 남은 질문을 모두 써서 확인한다.
    await db.query('DELETE FROM couple_questions');
    const http = request(app.getHttpServer());
    for (const day of ['2031-01-01', '2031-01-02', '2031-01-03'])
      await at(`${day}T00:00:00Z`);
    const res = await http
      .get('/api/questions/today')
      .set('X-User-Id', ME)
      .expect(404);
    expect(res.body.error.code).toBe('QUESTION_NOT_AVAILABLE');
  });
});
