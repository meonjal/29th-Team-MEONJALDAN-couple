import {
  createParamDecorator,
  Injectable,
  type CanActivate,
  type ExecutionContext,
} from '@nestjs/common';
import { isUUID } from 'class-validator';
import type { IncomingMessage } from 'node:http';
import { ApiHttpException } from './error-response';

export const USER_ID_HEADER = 'X-User-Id';

type IdentifiedRequest = IncomingMessage & { userId?: string };

/**
 * 로그인 전 임시 식별 가드(ADR 0008). `X-User-Id` 헤더의 UUID를 요청에 넣는다.
 * 컨트롤러와 서비스는 헤더를 직접 읽지 않고 `@CurrentUserId()`만 쓴다.
 * 로그인이 생기면 이 가드만 토큰 검증 가드로 바꾼다.
 */
@Injectable()
export class UserIdGuard implements CanActivate {
  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest<IdentifiedRequest>();
    const value = request.headers[USER_ID_HEADER.toLowerCase()];
    if (typeof value !== 'string' || !isUUID(value))
      throw new ApiHttpException(
        400,
        'USER_ID_REQUIRED',
        `${USER_ID_HEADER} 헤더에 사용자 UUID가 필요합니다.`,
      );
    request.userId = value.toLowerCase();
    return true;
  }
}

export const CurrentUserId = createParamDecorator(
  (_data: unknown, context: ExecutionContext): string => {
    const { userId } = context.switchToHttp().getRequest<IdentifiedRequest>();
    if (!userId) throw new Error('UserIdGuard가 적용되지 않았습니다.');
    return userId;
  },
);

export const userIdHeader = {
  name: USER_ID_HEADER,
  required: true,
  description: '로그인 전 임시 사용자 식별자(UUID). ADR 0008',
  schema: {
    type: 'string',
    format: 'uuid',
    example: '6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f',
  },
} as const;

export const userIdRequiredResponse = {
  summary: '사용자 식별자 없음',
  value: {
    error: {
      code: 'USER_ID_REQUIRED',
      message: `${USER_ID_HEADER} 헤더에 사용자 UUID가 필요합니다.`,
    },
  },
};
