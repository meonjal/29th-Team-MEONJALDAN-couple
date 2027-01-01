import { isUUID } from 'class-validator';
import { InvalidQuestionUser } from '../question.errors';

export class GetTodayQuestionCommand {
  constructor(
    readonly userId: string,
    readonly now: Date = new Date(),
  ) {
    if (typeof userId !== 'string' || !isUUID(userId))
      throw new InvalidQuestionUser('사용자 UUID가 필요합니다.');
    if (!(now instanceof Date) || Number.isNaN(now.getTime()))
      throw new InvalidQuestionUser('조회 시각이 올바르지 않습니다.');
  }
}

export type GetTodayQuestionResult = {
  number: number;
  content: string;
  myAnswered: boolean;
  partnerAnswered: boolean;
};
