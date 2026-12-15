import type { Type } from '@nestjs/common';
import { ApiProperty } from '@nestjs/swagger';

export function ApiResponse<T>(model: Type<T>) {
  class Response {
    @ApiProperty({ type: model }) data!: T;
  }
  return Response;
}
