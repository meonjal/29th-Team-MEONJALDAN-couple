import {
  Catch,
  HttpStatus,
  type ArgumentsHost,
  type ExceptionFilter,
} from '@nestjs/common';
import { replyError } from '../../app/http/error-response';
import {
  InvalidQuestionUser,
  QuestionCoupleNotFound,
  QuestionNotAvailable,
  QuestionUserNotFound,
} from '../application';

type QuestionError =
  | InvalidQuestionUser
  | QuestionUserNotFound
  | QuestionCoupleNotFound
  | QuestionNotAvailable;

export const questionErrors = {
  USER_ID_REQUIRED: 'X-User-Id 헤더에 사용자 UUID가 필요합니다.',
  USER_NOT_FOUND: '사용자를 찾을 수 없습니다.',
  COUPLE_NOT_FOUND: '연결된 커플이 없습니다.',
  QUESTION_NOT_AVAILABLE: '오늘 낼 질문이 남아 있지 않습니다.',
} as const;

@Catch(
  InvalidQuestionUser,
  QuestionUserNotFound,
  QuestionCoupleNotFound,
  QuestionNotAvailable,
)
export class QuestionErrorFilter implements ExceptionFilter {
  catch(error: QuestionError, host: ArgumentsHost) {
    const code: keyof typeof questionErrors =
      error instanceof QuestionUserNotFound
        ? 'USER_NOT_FOUND'
        : error instanceof QuestionCoupleNotFound
          ? 'COUPLE_NOT_FOUND'
          : error instanceof QuestionNotAvailable
            ? 'QUESTION_NOT_AVAILABLE'
            : 'USER_ID_REQUIRED';
    const status =
      code === 'USER_ID_REQUIRED'
        ? HttpStatus.BAD_REQUEST
        : HttpStatus.NOT_FOUND;
    replyError(host, status, { code, message: questionErrors[code] });
  }
}
