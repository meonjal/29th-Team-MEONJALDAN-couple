import { ApiResponse } from '../../../app/http/success-response';
import { ApiProperty, ApiSchema } from '@nestjs/swagger';

@ApiSchema({ description: '우리 커플의 오늘 질문과 답변 상태' })
export class TodayQuestionResponse {
  @ApiProperty({
    type: 'integer',
    minimum: 1,
    example: 23,
    description: '이 커플이 받은 n번째 질문',
  })
  number!: number;

  @ApiProperty({
    example: '요즘 서로에게 가장 고마웠던 순간은 언제였나요?',
    description: '질문 본문',
  })
  content!: string;

  @ApiProperty({ example: false, description: '내가 답했는지' })
  myAnswered!: boolean;

  @ApiProperty({ example: true, description: '상대가 답했는지' })
  partnerAnswered!: boolean;
}

@ApiSchema({ description: '오늘의 질문 조회 결과' })
export class TodayQuestionApiResponse extends ApiResponse(
  TodayQuestionResponse,
) {}
