import { Controller, Get } from '@nestjs/common';
import { ApiOperation, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { HealthResponseDto } from './health.dto';

@ApiTags('health')
@Controller('health')
export class HealthController {
  @Get()
  @ApiOkResponse({
    type: HealthResponseDto,
    description: '서버가 실행 중입니다.',
    examples: { healthy: { summary: '정상 응답', value: { status: 'ok' } } },
  })
  @ApiOperation({
    summary: '서버 실행 상태 확인',
    description:
      '프로세스가 HTTP 요청에 응답하는지 확인합니다. 데이터베이스 연결 상태가 필요하면 GET /api/ready를 사용하세요.',
  })
  getHealth(): HealthResponseDto {
    return { status: 'ok' };
  }
}
