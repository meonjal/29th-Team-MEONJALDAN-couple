import { Injectable } from '@nestjs/common';
import { kstDateOf } from '../domain/kst-date';
import {
  QuestionCoupleNotFound,
  QuestionUserNotFound,
  type GetTodayQuestionCommand,
  type GetTodayQuestionResult,
  type QuestionUseCase,
} from './index';
import { QuestionQueryPort } from './outbound/question-query.port';
import { QuestionTx } from './question.tx';

@Injectable()
export class QuestionService implements QuestionUseCase {
  constructor(
    private readonly tx: QuestionTx,
    private readonly queries: QuestionQueryPort,
  ) {}

  async getToday(
    command: GetTodayQuestionCommand,
  ): Promise<GetTodayQuestionResult> {
    const member = await this.queries.findMember(command.userId);
    if (!member) throw new QuestionUserNotFound();
    if (!member.coupleId) throw new QuestionCoupleNotFound();
    const assigned = await this.tx.assignToday(
      member.coupleId,
      kstDateOf(command.now),
    );
    const answers = await this.queries.findAnswerState(
      assigned.id,
      command.userId,
    );
    return { number: assigned.number, content: assigned.content, ...answers };
  }
}
