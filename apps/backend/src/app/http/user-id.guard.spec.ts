import { ExecutionContextHost } from '@nestjs/core/helpers/execution-context-host';
import { ApiHttpException } from './error-response';
import { UserIdGuard } from './user-id.guard';

function contextWith(headers: Record<string, string | string[] | undefined>) {
  const request: { headers: typeof headers; userId?: string } = { headers };
  const context = new ExecutionContextHost([request]);
  return { request, context };
}

describe('UserIdGuard', () => {
  const guard = new UserIdGuard();

  it('UUID 헤더를 요청의 사용자 ID로 넣는다', () => {
    const { request, context } = contextWith({
      'x-user-id': '6F1C2A4E-3B5D-4C7E-9F10-2A3B4C5D6E7F',
    });
    expect(guard.canActivate(context)).toBe(true);
    expect(request.userId).toBe('6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f');
  });

  it.each([{}, { 'x-user-id': 'user-1' }, { 'x-user-id': ['a', 'b'] }])(
    '헤더가 없거나 UUID가 아니면 400 USER_ID_REQUIRED (%o)',
    (headers) => {
      const { context } = contextWith(headers);
      try {
        guard.canActivate(context);
        throw new Error('통과하면 안 된다');
      } catch (error) {
        expect(error).toBeInstanceOf(ApiHttpException);
        expect((error as ApiHttpException).getStatus()).toBe(400);
        expect((error as ApiHttpException).detail.code).toBe(
          'USER_ID_REQUIRED',
        );
      }
    },
  );
});
