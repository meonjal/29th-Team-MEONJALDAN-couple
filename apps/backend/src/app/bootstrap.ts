import { Logger } from '@nestjs/common';
import { SwaggerModule } from '@nestjs/swagger';
import { writeFileSync } from 'node:fs';
import { createApp, createOpenApiDocument, GLOBAL_PREFIX } from './create-app';
import type { ApiDefinition } from './create-app';

export async function bootstrap(api: ApiDefinition) {
  const output = process.env.OPENAPI_OUTPUT;
  const app = await createApp(api, output ? { logger: false } : {});
  const document = createOpenApiDocument(app, api.service);
  if (output) {
    try {
      writeFileSync(output, JSON.stringify(document, null, 2) + '\n');
    } finally {
      await app.close();
    }
    return;
  }
  app.enableShutdownHooks();
  SwaggerModule.setup('docs', app, document);
  const port = process.env.PORT || 3000;
  await app.listen(port);
  // Nx가 서버 준비 완료를 기다릴 때 사용한다.
  if (process.env.NX_READY_SIGNAL_SOCKET) {
    try {
      const load = new Function('s', 'return import(s)') as (
        s: string,
      ) => Promise<{ emitReadySignal(server: unknown): boolean }>;
      (await load('@nx/js/ready-signal')).emitReadySignal(app.getHttpServer());
    } catch {
      // @nx/js가 없으면 무시한다.
    }
  }
  Logger.log(`${api.service}: http://localhost:${port}/${GLOBAL_PREFIX}`);
  Logger.log(`📄 Swagger: http://localhost:${port}/docs`);
}
