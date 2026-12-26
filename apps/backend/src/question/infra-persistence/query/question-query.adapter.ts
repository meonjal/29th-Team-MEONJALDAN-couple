import { Injectable } from '@nestjs/common';
import { eq } from 'drizzle-orm';
import { Database } from '../../../app/persistence.module';
import { questionAnswers, users } from '../../../app/schema';
import type {
  AnswerState,
  QuestionMember,
  QuestionQueryPort,
} from '../../application/outbound/question-query.port';

@Injectable()
export class QuestionQueryAdapter implements QuestionQueryPort {
  constructor(private readonly db: Database) {}

  async findMember(userId: string): Promise<QuestionMember | null> {
    const [row] = await this.db.client
      .select({ coupleId: users.coupleId })
      .from(users)
      .where(eq(users.id, userId));
    return row ?? null;
  }

  async findAnswerState(
    coupleQuestionId: string,
    userId: string,
  ): Promise<AnswerState> {
    const rows = await this.db.client
      .select({ userId: questionAnswers.userId })
      .from(questionAnswers)
      .where(eq(questionAnswers.coupleQuestionId, coupleQuestionId));
    return {
      myAnswered: rows.some((r) => r.userId === userId),
      partnerAnswered: rows.some((r) => r.userId !== userId),
    };
  }
}
