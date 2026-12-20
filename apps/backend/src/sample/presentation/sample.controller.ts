import {
  ApiErrorResponse,
  databaseUnavailableResponse,
} from '../../app/http/error-response';
import { uuidParam } from '../../app/http/validation';
import {
  Body,
  Controller,
  Get,
  Param,
  Post,
  UseFilters,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBadRequestResponse,
  ApiOperation,
  ApiBody,
  getSchemaPath,
  ApiExtraModels,
  ApiCreatedResponse,
  ApiNotFoundResponse,
  ApiOkResponse,
  ApiParam,
  ApiServiceUnavailableResponse,
  ApiTags,
} from '@nestjs/swagger';
import { DatabaseGuard } from '../../app/persistence.module';
import {
  GetSampleCommand,
  RegisterSampleCommand,
  SampleUseCase,
} from '../application';
import { GetSampleApiResponse } from './dto/get-sample.response';
import { RegisterSampleRequest } from './dto/register-sample.request';
import { RegisterSampleApiResponse } from './dto/register-sample.response';
import { SampleErrorFilter } from './sample-error.filter';

const idExample = 'a4ffd061-9852-487b-a36b-e3bbccb69bc1';
@ApiExtraModels(RegisterSampleRequest)
@ApiTags('sample')
@ApiBadRequestResponse({
  type: ApiErrorResponse,
  description: '입력 오류',
  examples: {
    invalid: {
      summary: '입력 검증 실패',
      value: {
        error: { code: 'VALIDATION_FAILED', message: '입력값을 확인하세요.' },
      },
    },
  },
})
@ApiServiceUnavailableResponse(databaseUnavailableResponse)
@UseGuards(DatabaseGuard)
@UseFilters(SampleErrorFilter)
@Controller('samples')
export class SampleController {
  constructor(private readonly samples: SampleUseCase) {}

  @Post()
  @ApiOperation({
    summary: '샘플 등록',
    description:
      '개발용 API입니다. 앞뒤 공백을 제외한 1~100자의 이름을 등록합니다.',
  })
  @ApiBody({
    schema: { $ref: getSchemaPath(RegisterSampleRequest) },
    examples: {
      sample: { summary: '샘플 이름', value: { name: '첫 데이트' } },
    },
  })
  @ApiCreatedResponse({
    type: RegisterSampleApiResponse,
    examples: {
      registered: { summary: '등록 성공', value: { data: { id: idExample } } },
    },
  })
  async registerSample(
    @Body() body: RegisterSampleRequest,
  ): Promise<RegisterSampleApiResponse> {
    const { id } = await this.samples.register(
      new RegisterSampleCommand(body.name),
    );
    return { data: { id } };
  }

  @Get(':id')
  @ApiOperation({
    summary: '샘플 조회',
    description: '개발용 API입니다. 등록 시 반환된 UUID로 샘플을 조회합니다.',
  })
  @ApiParam({ name: 'id', format: 'uuid', example: idExample })
  @ApiOkResponse({
    type: GetSampleApiResponse,
    examples: {
      found: {
        summary: '조회 성공',
        value: { data: { id: idExample, name: '첫 데이트' } },
      },
    },
  })
  @ApiNotFoundResponse({
    type: ApiErrorResponse,
    description: '샘플 없음',
    examples: {
      missing: {
        summary: '미등록 식별자',
        value: {
          error: {
            code: 'SAMPLE_NOT_FOUND',
            message: '샘플을 찾을 수 없습니다.',
          },
        },
      },
    },
  })
  async getSample(
    @Param('id', uuidParam('id')) id: string,
  ): Promise<GetSampleApiResponse> {
    const sample = await this.samples.get(new GetSampleCommand(id));
    return { data: { id: sample.id, name: sample.name } };
  }
}
