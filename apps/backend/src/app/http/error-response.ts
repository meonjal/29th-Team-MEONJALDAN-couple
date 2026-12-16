import {
  Catch,
  HttpException,
  type ArgumentsHost,
  type ExceptionFilter,
} from '@nestjs/common';
import { ApiProperty, ApiPropertyOptional, ApiSchema } from '@nestjs/swagger';
import { STATUS_CODES, type ServerResponse } from 'node:http';

@ApiSchema({ description: '오류 식별자와 사용자에게 표시할 메시지입니다.' })
export class ApiErrorDetail {
  @ApiProperty({
    type: String,
    description: '클라이언트가 분기할 고정 오류 코드',
    example: 'DATABASE_UNAVAILABLE',
  })
  code!: string;
  @ApiProperty({ type: String, description: '오류 사유' }) message!: string;
  @ApiPropertyOptional({
    type: 'object',
    description: '입력 필드별 검증 오류 목록',
    additionalProperties: { type: 'array', items: { type: 'string' } },
  })
  fields?: Record<string, string[]>;
}

export class ApiHttpException extends HttpException {
  readonly detail: ApiErrorDetail;
  constructor(
    status: number,
    code: string,
    message: string,
    fields?: Record<string, string[]>,
  ) {
    super(message, status);
    this.detail = { code, message, ...(fields && { fields }) };
  }
}

export function replyError(
  host: ArgumentsHost,
  status: number,
  error: ApiErrorDetail,
) {
  const res = host.switchToHttp().getResponse<ServerResponse>();
  if (res.headersSent) {
    res.end();
    return;
  }
  res.statusCode = status;
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.end(JSON.stringify({ error }));
}

@Catch()
export class HttpErrorFilter implements ExceptionFilter {
  catch(error: unknown, host: ArgumentsHost) {
    if (error instanceof ApiHttpException) {
      replyError(host, error.getStatus(), error.detail);
      return;
    }
    const status =
      error instanceof HttpException
        ? error.getStatus()
        : error instanceof Error && 'statusCode' in error
          ? error.statusCode
          : undefined;
    if (
      typeof status === 'number' &&
      Number.isInteger(status) &&
      status >= 400 &&
      status < 500
    ) {
      const code =
        (
          {
            400: 'BAD_REQUEST',
            401: 'UNAUTHORIZED',
            403: 'FORBIDDEN',
            404: 'ROUTE_NOT_FOUND',
            413: 'PAYLOAD_TOO_LARGE',
          } as Record<number, string>
        )[status] ?? 'HTTP_CLIENT_ERROR';
      replyError(host, status, {
        code,
        message: STATUS_CODES[status] ?? '요청을 처리할 수 없습니다.',
      });
      return;
    }
    replyError(host, error instanceof HttpException ? error.getStatus() : 500, {
      code: 'INTERNAL_ERROR',
      message: '서버에서 요청을 처리하지 못했습니다.',
    });
  }
}

@ApiSchema({ description: '실패한 요청의 오류 정보입니다.' })
export class ApiErrorResponse {
  @ApiProperty({ type: ApiErrorDetail, description: '요청 실패 원인' })
  error!: ApiErrorDetail;
}

export const databaseUnavailableResponse = {
  type: ApiErrorResponse,
  description: 'DB 연결 불가',
  examples: {
    unavailable: {
      summary: 'DB를 사용할 수 없음',
      value: {
        error: {
          code: 'DATABASE_UNAVAILABLE',
          message: 'DB 연결이 필요합니다.',
        },
      },
    },
  },
};
