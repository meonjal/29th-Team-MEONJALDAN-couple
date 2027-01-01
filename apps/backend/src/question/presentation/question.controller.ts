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
import { Controller, Get, UseFilters, UseGuards } from '@nestjs/common';
import {
  ApiBadRequestResponse,
  ApiHeader,
  ApiNotFoundResponse,
  ApiOkResponse,
  ApiOperation,
  ApiServiceUnavailableResponse,
  ApiTags,
} from '@nestjs/swagger';
import { DatabaseGuard } from '../../app/persistence.module';
import { GetTodayQuestionCommand, QuestionUseCase } from '../application';
import { TodayQuestionApiResponse } from './dto/get-today-question.response';
import { QuestionErrorFilter, questionErrors } from './question-error.filter';

function notFound(code: keyof typeof questionErrors, summary: string) {
  return { summary, value: { error: { code, message: questionErrors[code] } } };
}

@ApiTags('question')
@ApiHeader(userIdHeader)
@ApiServiceUnavailableResponse(databaseUnavailableResponse)
@UseGuards(UserIdGuard, DatabaseGuard)
@UseFilters(QuestionErrorFilter)
@Controller('questions')
export class QuestionController {
  constructor(private readonly questions: QuestionUseCase) {}

  @Get('today')
  @ApiOperation({
    summary: '오늘의 질문 조회',
    description:
      '요청한 사용자 커플의 오늘(KST) 질문과 두 사람의 답변 여부를 돌려줍니다. 오늘 배정한 질문이 없으면 다음 순서의 질문을 배정해 돌려주므로, 같은 날에는 몇 번 호출해도 같은 질문입니다. X-User-Id 헤더가 필요합니다.',
  })
  @ApiOkResponse({
    type: TodayQuestionApiResponse,
    examples: {
      partnerAnswered: {
        summary: '상대만 답함',
        value: {
          data: {
            number: 23,
            content: '요즘 서로에게 가장 고마웠던 순간은 언제였나요?',
            myAnswered: false,
            partnerAnswered: true,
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
    description: '사용자, 커플 또는 남은 질문 없음',
    examples: {
      user: notFound('USER_NOT_FOUND', '없는 사용자'),
      couple: notFound('COUPLE_NOT_FOUND', '커플이 연결되지 않음'),
      question: notFound('QUESTION_NOT_AVAILABLE', '남은 질문 없음'),
    },
  })
  async getTodayQuestion(
    @CurrentUserId() userId: string,
  ): Promise<TodayQuestionApiResponse> {
    const today = await this.questions.getToday(
      new GetTodayQuestionCommand(userId),
    );
    return { data: today };
  }
}
