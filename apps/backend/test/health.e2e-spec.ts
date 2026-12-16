import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { createApp, createOpenApiDocument } from '../src/app/create-app';

describe('GET /api/health', () => {
  let app: INestApplication;

  beforeAll(async () => {
    app = await createApp({ logger: false });
    await app.init();
  });

  afterAll(async () => {
    await app.close();
  });

  it('기본 서버와 OpenAPI에서 sample 경로를 제외한다', async () => {
    await request(app.getHttpServer()).post('/api/samples').expect(404);
    expect(Object.keys(createOpenApiDocument(app).paths)).not.toContain(
      '/api/samples',
    );
  });

  it('200과 상태 ok를 돌려준다', async () => {
    const response = await request(app.getHttpServer()).get('/api/health');

    expect(response.status).toBe(200);
    expect(response.body).toEqual({ status: 'ok' });
  });
});
