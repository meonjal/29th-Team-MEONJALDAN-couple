import { requestValidationPipe } from './http/validation';
import { HttpErrorFilter } from './http/error-response';
import { INestApplication } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DocumentBuilder, OpenAPIObject, SwaggerModule } from '@nestjs/swagger';
import type { DynamicModule } from '@nestjs/common';
import type { IncomingMessage, ServerResponse } from 'node:http';

export interface ApiDefinition {
  service: 'user-api' | 'admin-api';
  root: DynamicModule;
}

export const GLOBAL_PREFIX = 'api';

/**
 * 서버 실행, OpenAPI 생성, E2E 테스트가 같은 설정을 쓰도록 앱 생성을 한곳에 둔다.
 */
export async function createApp(
  api: ApiDefinition,
  options: { logger?: false } = {},
): Promise<INestApplication> {
  const app = await NestFactory.create(api.root, options);
  app.use((_req: IncomingMessage, res: ServerResponse, next: () => void) => {
    res.setHeader('X-Couple-Service', api.service);
    next();
  });
  app.useGlobalPipes(requestValidationPipe());
  app.useGlobalFilters(new HttpErrorFilter());
  app.setGlobalPrefix(GLOBAL_PREFIX);
  return app;
}

export function createOpenApiDocument(
  app: INestApplication,
  service: ApiDefinition['service'],
): OpenAPIObject {
  const config = new DocumentBuilder()
    .setTitle(service === 'user-api' ? 'Couple API' : 'Couple Admin API')
    .setDescription(
      '상태 확인 경로는 인증 없이 호출할 수 있습니다. X-Couple-Service 응답 헤더로 실행 중인 API를 확인하세요.',
    )
    .addTag('health', '프로세스, 데이터베이스 연결 및 배포 버전 확인')
    .setVersion('0.0.1')
    .build();
  // operationId를 메서드 이름으로 둬서 생성되는 훅 이름을 짧게 유지한다. (예: useGetHealth)
  return SwaggerModule.createDocument(app, config, {
    operationIdFactory: (_controllerKey, methodKey) => methodKey,
  });
}
