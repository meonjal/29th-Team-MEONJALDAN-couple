import { userApi } from '../src/app/user-api.module';
import { adminApi } from '../src/app/admin-api.module';
import { createApp, createOpenApiDocument } from '../src/app/create-app';

describe.each([userApi(true), adminApi])('$service Swagger', (api) => {
  it('호출 조건, 요청과 응답 예시, 모델 설명을 제공한다', async () => {
    const app = await createApp(api, { logger: false });
    try {
      const document = createOpenApiDocument(app, api.service);
      for (const [url, path] of Object.entries(document.paths)) {
        for (const method of [
          'get',
          'post',
          'patch',
          'put',
          'delete',
        ] as const) {
          const operation = path[method];
          if (!operation) continue;
          expect({
            url,
            summary: operation.summary,
            description: operation.description,
          }).toEqual({
            url,
            summary: expect.stringMatching(/\S/),
            description: expect.stringMatching(/\S/),
          });

          for (const [status, response] of Object.entries(
            operation.responses,
          )) {
            if (!response) throw Error(`${url} ${status} 응답 정의 누락`);
            if (status === '204' || '$ref' in response) continue;
            const examples = response.content?.['application/json']?.examples;
            expect({
              url,
              status,
              examples: Object.values(examples ?? {}),
            }).toMatchObject({
              url,
              status,
              examples: expect.arrayContaining([
                expect.objectContaining({
                  summary: expect.stringMatching(/\S/),
                  value: expect.anything(),
                }),
              ]),
            });
          }
          const body = operation.requestBody;
          if (!body || '$ref' in body) continue;
          const json = body.content['application/json'];
          if (!json) continue;
          expect({
            url,
            examples: Object.values(json.examples ?? {}),
          }).toMatchObject({
            url,
            examples: expect.arrayContaining([
              expect.objectContaining({
                summary: expect.stringMatching(/\S/),
                value: expect.any(Object),
              }),
            ]),
          });
        }
      }
      const missing: string[] = [];
      for (const [name, schema] of Object.entries(
        document.components?.schemas ?? {},
      )) {
        if ('$ref' in schema) continue;
        if (!schema.description?.trim()) missing.push(name);
        for (const [key, field] of Object.entries(schema.properties ?? {})) {
          if ('$ref' in field || !field.description?.trim())
            missing.push(name + '.' + key);
        }
      }

      expect(missing).toEqual([]);
    } finally {
      await app.close();
    }
  });
});
