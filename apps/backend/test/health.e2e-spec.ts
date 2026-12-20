import { userApi } from '../src/app/user-api.module';
import { adminApi } from '../src/app/admin-api.module';
import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { createApp, createOpenApiDocument } from '../src/app/create-app';

describe.each([userApi(), adminApi])('$service', (api) => {
  let app: INestApplication;

  beforeAll(async () => {
    app = await createApp(api, { logger: false });
    await app.init();
  });

  afterAll(async () => {
    await app.close();
  });

  it('기본 서버와 OpenAPI에서 sample 경로를 제외한다', async () => {
    await request(app.getHttpServer()).post('/api/samples').expect(404);
    expect(
      Object.keys(createOpenApiDocument(app, api.service).paths),
    ).not.toContain('/api/samples');
  });

  it('200과 상태 ok를 돌려준다', async () => {
    const response = await request(app.getHttpServer()).get('/api/health');

    expect(response.headers['x-couple-service']).toBe(api.service);
    expect(response.status).toBe(200);
    expect(response.body).toEqual({ status: 'ok' });
  });
});
