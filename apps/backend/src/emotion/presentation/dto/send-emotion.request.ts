import { ApiProperty, ApiPropertyOptional, ApiSchema } from '@nestjs/swagger';
import { IsIn, IsOptional, IsUUID } from 'class-validator';
import { EMOTION_TYPES, type EmotionType } from '../../application';

@ApiSchema({ description: '감정(마음) 전송 요청' })
export class SendEmotionRequest {
  @ApiProperty({
    enum: EMOTION_TYPES,
    example: 'LOVE',
    description: '전송할 감정 종류 (LOVE, MISS_YOU, SORRY, UPSET)',
  })
  @IsIn(EMOTION_TYPES, {
    message: 'LOVE, MISS_YOU, SORRY, UPSET 중 하나여야 합니다.',
  })
  type!: EmotionType;

  @ApiPropertyOptional({
    type: 'string',
    format: 'uuid',
    example: 'a4ffd061-9852-487b-a36b-e3bbccb69bc1',
    description: '답장할 원본 수신 감정 UUID. 새 마음 전송이면 생략한다.',
  })
  @IsOptional()
  @IsUUID('4', { message: '올바른 UUID가 필요합니다.' })
  replyToId?: string;
}
