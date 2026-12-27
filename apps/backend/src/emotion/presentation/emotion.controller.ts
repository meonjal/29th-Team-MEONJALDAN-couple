import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Post,
  UseFilters,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBadRequestResponse,
  ApiBody,
  ApiCreatedResponse,
  ApiExtraModels,
  ApiHeader,
  ApiNotFoundResponse,
  ApiOkResponse,
  ApiOperation,
  ApiParam,
  ApiServiceUnavailableResponse,
  ApiTags,
  getSchemaPath,
} from '@nestjs/swagger';
import {
  ApiErrorResponse,
  databaseUnavailableResponse,
} from '../../app/http/error-response';
import {
  CurrentUserId,
  UserIdGuard,
  userIdHeader,
  userIdRequiredResponse,
} from '../../app/http/user-id.guard';
import { uuidParam } from '../../app/http/validation';
import { DatabaseGuard } from '../../app/persistence.module';
import {
  EmotionUseCase,
  GetLatestEmotionCommand,
  ReadEmotionCommand,
  SendEmotionCommand,
} from '../application';
import {
  EmotionApiResponse,
  LatestEmotionApiResponse,
} from './dto/emotion.response';
import { SendEmotionRequest } from './dto/send-emotion.request';
import { EmotionErrorFilter, emotionErrors } from './emotion-error.filter';

const emotionIdExample = 'a4ffd061-9852-487b-a36b-e3bbccb69bc1';
const partnerIdExample = '7a2d3b5f-4c6e-4d8f-8a21-3b4c5d6e7f80';
const myIdExample = '6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f';

function notFound(code: keyof typeof emotionErrors, summary: string) {
  return { summary, value: { error: { code, message: emotionErrors[code] } } };
}

@ApiExtraModels(SendEmotionRequest)
@ApiTags('emotion')
@ApiHeader(userIdHeader)
@ApiServiceUnavailableResponse(databaseUnavailableResponse)
@UseGuards(UserIdGuard, DatabaseGuard)
@UseFilters(EmotionErrorFilter)
@Controller('emotions')
export class EmotionController {
  constructor(private readonly emotions: EmotionUseCase) {}

  @Get('latest')
  @ApiOperation({
    summary: '최신 감정 조회',
    description:
      '요청한 사용자가 24시간 이내에 받은 최신 감정과 내가 보낸 최신 감정을 돌려줍니다. X-User-Id 헤더가 필요합니다.',
  })
  @ApiOkResponse({
    type: LatestEmotionApiResponse,
    examples: {
      received: {
        summary: '미확인 수신 감정이 있음',
        value: {
          data: {
            latestReceived: {
              id: emotionIdExample,
              type: 'MISS_YOU',
              senderId: partnerIdExample,
              replyToId: null,
              createdAt: '2026-12-27T12:00:00.000Z',
              readAt: null,
            },
            latestSent: {
              id: 'b500e172-0963-498c-b47c-f4ccddc70cd2',
              type: 'LOVE',
              senderId: myIdExample,
              replyToId: null,
              createdAt: '2026-12-27T11:30:00.000Z',
              readAt: null,
            },
          },
        },
      },
    },
  })
  @ApiBadRequestResponse({
    type: ApiErrorResponse,
    description: '사용자 식별자 없음 또는 형식 오류',
    examples: { missing: userIdRequiredResponse },
  })
  @ApiNotFoundResponse({
    type: ApiErrorResponse,
    description: '사용자 또는 커플 없음',
    examples: {
      user: notFound('USER_NOT_FOUND', '없는 사용자'),
      couple: notFound('COUPLE_NOT_FOUND', '커플이 연결되지 않음'),
    },
  })
  async getLatestEmotion(
    @CurrentUserId() userId: string,
  ): Promise<LatestEmotionApiResponse> {
    const latest = await this.emotions.getLatest(
      new GetLatestEmotionCommand(userId),
    );
    return { data: latest };
  }

  @Post()
  @ApiOperation({
    summary: '마음 보내기·답장하기',
    description:
      '상대방에게 4종 감정(LOVE, MISS_YOU, SORRY, UPSET) 중 하나를 보냅니다. replyToId를 넣으면 원본 수신 감정도 함께 읽음 처리합니다. X-User-Id 헤더가 필요합니다.',
  })
  @ApiBody({
    schema: { $ref: getSchemaPath(SendEmotionRequest) },
    examples: {
      send: { summary: '새 마음 보내기', value: { type: 'LOVE' } },
      reply: {
        summary: '받은 마음에 답장',
        value: { type: 'MISS_YOU', replyToId: emotionIdExample },
      },
    },
  })
  @ApiCreatedResponse({
    type: EmotionApiResponse,
    examples: {
      sent: {
        summary: '전송 성공',
        value: {
          data: {
            id: 'b500e172-0963-498c-b47c-f4ccddc70cd2',
            type: 'LOVE',
            senderId: myIdExample,
            replyToId: null,
            createdAt: '2026-12-27T12:05:00.000Z',
            readAt: null,
          },
        },
      },
    },
  })
  @ApiBadRequestResponse({
    type: ApiErrorResponse,
    description: '사용자 식별자 오류 또는 입력값 검증 실패',
    examples: {
      missing: userIdRequiredResponse,
      invalid: {
        summary: '입력 검증 실패',
        value: {
          error: {
            code: 'VALIDATION_FAILED',
            message: '입력값을 확인하세요.',
          },
        },
      },
    },
  })
  @ApiNotFoundResponse({
    type: ApiErrorResponse,
    description: '사용자, 커플, 상대방 또는 답장 대상 감정 없음',
    examples: {
      user: notFound('USER_NOT_FOUND', '없는 사용자'),
      couple: notFound('COUPLE_NOT_FOUND', '커플이 연결되지 않음'),
      partner: notFound('PARTNER_NOT_FOUND', '상대방 없음'),
      emotion: notFound('EMOTION_NOT_FOUND', '답장 대상 감정 없음'),
    },
  })
  async sendEmotion(
    @CurrentUserId() userId: string,
    @Body() body: SendEmotionRequest,
  ): Promise<EmotionApiResponse> {
    const sent = await this.emotions.send(
      new SendEmotionCommand(userId, body.type, body.replyToId),
    );
    return { data: sent };
  }

  @Post(':id/read')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: '수신 감정 확인(읽음) 처리',
    description:
      '상대방에게 받은 감정을 확인(읽음) 처리합니다. 이미 읽은 감정에 다시 호출해도 멱등하게 기존 readAt을 돌려줍니다. X-User-Id 헤더가 필요합니다.',
  })
  @ApiParam({ name: 'id', format: 'uuid', example: emotionIdExample })
  @ApiOkResponse({
    type: EmotionApiResponse,
    examples: {
      read: {
        summary: '확인 완료',
        value: {
          data: {
            id: emotionIdExample,
            type: 'MISS_YOU',
            senderId: partnerIdExample,
            replyToId: null,
            createdAt: '2026-12-27T12:00:00.000Z',
            readAt: '2026-12-27T12:03:00.000Z',
          },
        },
      },
    },
  })
  @ApiBadRequestResponse({
    type: ApiErrorResponse,
    description: '사용자 식별자 오류 또는 경로 UUID 형식 오류',
    examples: {
      missing: userIdRequiredResponse,
      invalid: {
        summary: '경로 UUID 형식 오류',
        value: {
          error: {
            code: 'VALIDATION_FAILED',
            message: '입력값을 확인하세요.',
          },
        },
      },
    },
  })
  @ApiNotFoundResponse({
    type: ApiErrorResponse,
    description: '사용자, 커플 또는 수신 감정 없음',
    examples: {
      user: notFound('USER_NOT_FOUND', '없는 사용자'),
      couple: notFound('COUPLE_NOT_FOUND', '커플이 연결되지 않음'),
      emotion: notFound('EMOTION_NOT_FOUND', '수신 감정 없음'),
    },
  })
  async readEmotion(
    @CurrentUserId() userId: string,
    @Param('id', uuidParam('id')) id: string,
  ): Promise<EmotionApiResponse> {
    const read = await this.emotions.markRead(
      new ReadEmotionCommand(userId, id),
    );
    return { data: read };
  }
}
