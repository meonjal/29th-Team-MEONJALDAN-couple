import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminApi } from '../src/app/admin-api.module';
import { createApp } from '../src/app/create-app';
import { userApi } from '../src/app/user-api.module';

describe('GET /api/home', () => {
  let userApp: INestApplication;
  let adminApp: INestApplication;

  beforeAll(async () => {
    userApp = await createApp(userApi(), { logger: false });
    await userApp.init();
    adminApp = await createApp(adminApi, { logger: false });
    await adminApp.init();
  });

  afterAll(async () => {
    await userApp.close();
    await adminApp.close();
  });

  it('user-api에서 홈 요약 데이터를 data로 감싸 반환한다', async () => {
    const response = await request(userApp.getHttpServer()).get('/api/home');

    expect(response.status).toBe(200);
    expect(response.body).toEqual({
      data: {
        myName: '지민',
        partnerName: '서준',
        daysTogether: 128,
        unreadNotificationCount: 2,
        myCharacterAssetKey: 'character_me',
        partnerCharacterAssetKey: 'character_partner',
        latestHighlight: {
          type: 'DIARY',
          message: '서준님이 오늘의 일기를 남겼어요',
          ctaLabel: '읽기',
          targetId: 'diary-2026-12-20',
        },
      },
    });
  });

  it('admin-api에는 홈 경로를 노출하지 않는다', async () => {
    await request(adminApp.getHttpServer()).get('/api/home').expect(404);
  });
});
