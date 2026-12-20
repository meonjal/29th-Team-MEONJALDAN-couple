import type { Type } from '@nestjs/common';
import { ApiProperty } from '@nestjs/swagger';

export function ApiResponse<T>(model: Type<T>) {
  class Response {
    @ApiProperty({ type: model, description: '요청 처리 결과' }) data!: T;
  }
  return Response;
}
