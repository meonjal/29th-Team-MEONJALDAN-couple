import { userApi } from '../src/app/user-api.module';
import type { INestApplication } from '@nestjs/common';
import { TransactionHost } from '@nestjs-cls/transactional';
import {
  PostgreSqlContainer,
  type StartedPostgreSqlContainer,
} from '@testcontainers/postgresql';
import request from 'supertest';
import { Database } from '../src/app/persistence.module';
import { postgresEnv, testDatabase } from './test-database';
import { createApp } from '../src/app/create-app';
import {
  RegisterSampleCommand,
  GetSampleCommand,
  SampleNotFound,
  SampleUseCase,
} from '../src/sample/application';

it('DB가 설정되지 않으면 샘플 요청에 503을 반환한다', async () => {
  const original = process.env;
  process.env = { ...original, PGPASSWORD: '', PGPASSWORD_FILE: '' };
  try {
    const app = await createApp(userApi(true), { logger: false });
    try {
      await app.init();
      const http = request(app.getHttpServer());
      await http.get('/api/ready').expect(503);
      await http.post('/api/samples').send({ name: '첫 데이트' }).expect(503);
    } finally {
      await app.close();
    }
  } finally {
    process.env = original;
  }
});

describe('/api/samples', () => {
  let app: INestApplication;
  let postgres: StartedPostgreSqlContainer;
  const original = process.env;

  beforeAll(async () => {
    postgres = await new PostgreSqlContainer('postgres:17-alpine').start();
    process.env = {
      ...original,
      ...postgresEnv(postgres),
      BUILD_REVISION: 'a'.repeat(40),
    };
    app = await createApp(userApi(true), { logger: false });
    await app.init();
    const db = testDatabase(app.get(Database));
    await db.migrate();
  }, 120000);

  afterAll(async () => {
    process.env = original;
    await app?.close();
    await postgres?.stop();
  }, 30000);

  it('public 업무 테이블과 모든 컬럼에 비어 있지 않은 설명이 있다', async () => {
    const db = testDatabase(app.get(Database));
    // 호환 뷰 및 Drizzle 이력은 제외한다. 삭제된 컬럼과 시스템 컬럼도 검사하지 않는다.
    const missing = await db.query(`
      WITH tables AS (
        SELECT oid, relname FROM pg_class
        WHERE relnamespace = 'public'::regnamespace AND relkind IN ('r', 'p')
      )
      SELECT relname::text AS target
      FROM tables
      WHERE coalesce(obj_description(oid, 'pg_class'), '') !~ '[^[:space:]]'
      UNION ALL
      SELECT t.relname || '.' || a.attname AS target
      FROM tables t JOIN pg_attribute a ON a.attrelid = t.oid
      WHERE a.attnum > 0 AND NOT a.attisdropped
        AND coalesce(col_description(t.oid, a.attnum), '') !~ '[^[:space:]]'
      ORDER BY target
    `);
    expect(missing.map(({ target }) => target)).toEqual([]);
  });

  it('실제 DB 연결과 배포 커밋을 확인한다', async () => {
    const http = request(app.getHttpServer());
    await http.get('/api/ready').expect(200, { status: 'ok' });
    await http
      .get('/api/test')
      .expect(200, { status: 'ok', revision: 'a'.repeat(40) });
  });

  it('마이그레이션을 다시 실행해도 데이터가 유지된다', async () => {
    const db = testDatabase(app.get(Database));
    const before = await db.query('SELECT id FROM samples ORDER BY id');
    await db.migrate();
    expect(await db.query('SELECT id FROM samples ORDER BY id')).toEqual(
      before,
    );
  });

  it('등록한 샘플을 ID로 조회한다', async () => {
    const http = request(app.getHttpServer());
    const { body } = await http
      .post('/api/samples')
      .send({ name: ' 첫 데이트 ' })
      .expect(201);
    await http
      .get('/api/samples/' + body.data.id)
      .expect(200, { data: { id: body.data.id, name: '첫 데이트' } });
  });

  it('별도 조회 연결은 커밋 전 변경을 읽지 않는다', async () => {
    const samples = app.get(SampleUseCase);
    await app.get(TransactionHost).withTransaction(async () => {
      const { id } = await samples.register(
        new RegisterSampleCommand('미커밋'),
      );
      await expect(samples.get(new GetSampleCommand(id))).rejects.toThrow(
        SampleNotFound,
      );
    });
  });

  it('입력 오류와 조회 결과 없음을 구분한다', async () => {
    const http = request(app.getHttpServer());
    for (const name of [42, '  ', '가'.repeat(101)]) {
      await http.post('/api/samples').send({ name }).expect(400);
    }
    await http.get('/api/samples/invalid').expect(400, {
      error: {
        code: 'VALIDATION_FAILED',
        message: '입력값을 확인하세요.',
        fields: { id: ['올바른 UUID가 필요합니다.'] },
      },
    });
    const invalid = await http
      .post('/api/samples')
      .send({ extra: true })
      .expect(400);
    expect(invalid.body.error).toEqual({
      code: 'VALIDATION_FAILED',
      message: expect.any(String),
      fields: { extra: expect.any(Array), name: expect.any(Array) },
    });
    const missing = await http
      .get('/api/samples/00000000-0000-4000-8000-000000000000')
      .expect(404);
    expect(missing.body).toEqual({
      error: {
        code: 'SAMPLE_NOT_FOUND',
        message: '샘플을 찾을 수 없습니다.',
      },
    });
  });

  it('바깥 트랜잭션을 롤백해도 동시에 등록한 별도 요청은 유지된다', async () => {
    const samples = app.get(SampleUseCase);
    const host = app.get(TransactionHost);
    const rollback = host.withTransaction(async () => {
      await samples.register(new RegisterSampleCommand('롤백'));
      throw new Error('취소');
    });
    await Promise.all([
      expect(rollback).rejects.toThrow('취소'),
      samples.register(new RegisterSampleCommand('유지')),
    ]);
    const rows = await testDatabase(app.get(Database)).query(
      "SELECT name FROM samples WHERE name IN ('롤백', '유지')",
    );
    expect(rows).toEqual([{ name: '유지' }]);
  });
});
