import {
  Catch,
  HttpStatus,
  type ArgumentsHost,
  type ExceptionFilter,
} from '@nestjs/common';
import { replyError } from '../../app/http/error-response';
import {
  EmotionCoupleNotFound,
  EmotionNotFound,
  EmotionPartnerNotFound,
  EmotionUserNotFound,
} from '../application';

type EmotionError =
  | EmotionUserNotFound
  | EmotionCoupleNotFound
  | EmotionPartnerNotFound
  | EmotionNotFound;

export const emotionErrors = {
  USER_NOT_FOUND: '사용자를 찾을 수 없습니다.',
  COUPLE_NOT_FOUND: '연결된 커플이 없습니다.',
  PARTNER_NOT_FOUND: '커플 상대방을 찾을 수 없습니다.',
  EMOTION_NOT_FOUND: '감정 기록을 찾을 수 없습니다.',
} as const;

@Catch(
  EmotionUserNotFound,
  EmotionCoupleNotFound,
  EmotionPartnerNotFound,
  EmotionNotFound,
)
export class EmotionErrorFilter implements ExceptionFilter {
  catch(error: EmotionError, host: ArgumentsHost) {
    const code: keyof typeof emotionErrors =
      error instanceof EmotionUserNotFound
        ? 'USER_NOT_FOUND'
        : error instanceof EmotionCoupleNotFound
          ? 'COUPLE_NOT_FOUND'
          : error instanceof EmotionPartnerNotFound
            ? 'PARTNER_NOT_FOUND'
            : 'EMOTION_NOT_FOUND';
    replyError(host, HttpStatus.NOT_FOUND, {
      code,
      message: emotionErrors[code],
    });
  }
}
