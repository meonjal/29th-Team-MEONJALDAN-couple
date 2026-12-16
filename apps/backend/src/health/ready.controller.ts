import { ApiErrorResponse, ApiHttpException } from '../app/http/error-response';
import { Controller, Get, Header } from '@nestjs/common';
import {
  ApiOkResponse,
  ApiServiceUnavailableResponse,
  ApiTags,
} from '@nestjs/swagger';
import { Database } from '../app/persistence.module';
import { DeploymentResponseDto, HealthResponseDto } from './health.dto';

@ApiTags('health')
@Controller()
export class ReadyController {
  constructor(private readonly database: Database) {}

  @Get('test')
  @Header('Cache-Control', 'no-store')
  @ApiOkResponse({ type: DeploymentResponseDto })
  @ApiServiceUnavailableResponse({
    type: ApiErrorResponse,
    description: 'DB 연결 불가',
  })
  async getDeploymentStatus(): Promise<DeploymentResponseDto> {
    const health = await this.getReadiness();
    const revision = process.env.BUILD_REVISION ?? '';
    return {
      ...health,
      revision: /^[0-9a-f]{40}$/.test(revision) ? revision : 'local',
    };
  }

  @Get('ready')
  @Header('Cache-Control', 'no-store')
  @ApiOkResponse({ type: HealthResponseDto })
  @ApiServiceUnavailableResponse({
    type: ApiErrorResponse,
    description: 'DB 연결 불가',
  })
  async getReadiness(): Promise<HealthResponseDto> {
    if (!(await this.database.isReady().catch(() => false))) {
      throw new ApiHttpException(
        503,
        'DATABASE_UNAVAILABLE',
        'DB 연결이 필요합니다.',
      );
    }
    return { status: 'ok' };
  }
}
