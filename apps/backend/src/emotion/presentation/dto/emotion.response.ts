import { ApiProperty, ApiPropertyOptional, ApiSchema } from '@nestjs/swagger';
import { ApiResponse } from '../../../app/http/success-response';
import { EMOTION_TYPES, type EmotionType } from '../../application';

@ApiSchema({ description: '감정(마음) 전송 항목' })
export class EmotionItemResponse {
  @ApiProperty({
    type: 'string',
    format: 'uuid',
    example: 'a4ffd061-9852-487b-a36b-e3bbccb69bc1',
    description: '감정 UUID',
  })
  id!: string;

  @ApiProperty({
    enum: EMOTION_TYPES,
    example: 'MISS_YOU',
    description: '감정 종류',
  })
  type!: EmotionType;

  @ApiProperty({
    type: 'string',
    format: 'uuid',
    example: '7a2d3b5f-4c6e-4d8f-8a21-3b4c5d6e7f80',
    description: '보낸 사용자 UUID',
  })
  senderId!: string;

  @ApiProperty({
    type: 'string',
    format: 'uuid',
    nullable: true,
    example: null,
    description: '답장 대상 원본 감정 UUID. 새 전송이면 null',
  })
  replyToId!: string | null;

  @ApiProperty({
    type: 'string',
    format: 'date-time',
    example: '2026-12-27T12:00:00.000Z',
    description: '전송 시각(ISO 8601 UTC)',
  })
  createdAt!: string;

  @ApiProperty({
    type: 'string',
    format: 'date-time',
    nullable: true,
    example: null,
    description: '확인 시각(ISO 8601 UTC). 미확인이면 null',
  })
  readAt!: string | null;
}

@ApiSchema({ description: '커플의 최신 수신·발신 감정' })
export class LatestEmotionResponse {
  @ApiPropertyOptional({
    type: () => EmotionItemResponse,
    nullable: true,
    description:
      '24시간 이내에 상대방이 보낸 최신 감정. 없거나 만료됐으면 null',
  })
  latestReceived!: EmotionItemResponse | null;

  @ApiPropertyOptional({
    type: () => EmotionItemResponse,
    nullable: true,
    description: '내가 상대방에게 보낸 최신 감정. 없으면 null',
  })
  latestSent!: EmotionItemResponse | null;
}

@ApiSchema({ description: '최신 감정 조회 결과' })
export class LatestEmotionApiResponse extends ApiResponse(
  LatestEmotionResponse,
) {}

@ApiSchema({ description: '감정 전송·확인 결과' })
export class EmotionApiResponse extends ApiResponse(EmotionItemResponse) {}
