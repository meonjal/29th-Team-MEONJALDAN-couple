import { Injectable } from '@nestjs/common';
import { TransactionHost } from '@nestjs-cls/transactional';
import { and, asc, desc, eq, gt } from 'drizzle-orm';
import type { WriteAdapter } from '../../../app/persistence.module';
import { coupleQuestions, questions } from '../../../app/schema';
import type {
  AssignedQuestion,
  QuestionCommandPort,
} from '../../application/outbound/question-command.port';
import type { QuestionAssignment } from '../../domain/question-assignment';
import type {
  AssignedQuestionRef,
  QuestionCandidate,
} from '../../domain/question-assignment.props';
import { QuestionAssignmentMapper } from './question.mapper';

@Injectable()
export class QuestionCommandAdapter implements QuestionCommandPort {
  constructor(private readonly host: TransactionHost<WriteAdapter>) {}

  async findAssigned(
    coupleId: string,
    assignedOn: string,
  ): Promise<AssignedQuestion | null> {
    const [row] = await this.host.tx
      .select({
        id: coupleQuestions.id,
        number: coupleQuestions.number,
        content: questions.content,
      })
      .from(coupleQuestions)
      .innerJoin(questions, eq(questions.id, coupleQuestions.questionId))
      .where(
        and(
          eq(coupleQuestions.coupleId, coupleId),
          eq(coupleQuestions.assignedOn, assignedOn),
        ),
      );
    return row ?? null;
  }

  async findLatestAssigned(
    coupleId: string,
  ): Promise<AssignedQuestionRef | null> {
    const [row] = await this.host.tx
      .select({ number: coupleQuestions.number, seq: questions.seq })
      .from(coupleQuestions)
      .innerJoin(questions, eq(questions.id, coupleQuestions.questionId))
      .where(eq(coupleQuestions.coupleId, coupleId))
      .orderBy(desc(coupleQuestions.number))
      .limit(1);
    return row ?? null;
  }

  async findNextQuestion(
    afterSeq: number | null,
  ): Promise<QuestionCandidate | null> {
    const [row] = await this.host.tx
      .select({
        id: questions.id,
        seq: questions.seq,
        content: questions.content,
      })
      .from(questions)
      .where(afterSeq === null ? undefined : gt(questions.seq, afterSeq))
      .orderBy(asc(questions.seq))
      .limit(1);
    return row ?? null;
  }

  async insertIfAbsent(assignment: QuestionAssignment): Promise<boolean> {
    const inserted = await this.host.tx
      .insert(coupleQuestions)
      .values(QuestionAssignmentMapper.toEntity(assignment))
      .onConflictDoNothing()
      .returning({ id: coupleQuestions.id });
    return inserted.length > 0;
  }
}
