import { randomUUID } from 'node:crypto';
import { Injectable } from '@nestjs/common';
import { Transactional } from '@nestjs-cls/transactional';
import { QuestionAssignment } from '../domain/question-assignment';
import { QuestionNotAvailable } from './inbound/question.errors';
import {
  QuestionCommandPort,
  type AssignedQuestion,
} from './outbound/question-command.port';

// 동시 요청이 다른 날짜로 같은 번호를 먼저 가져간 경우에만 다시 시도한다.
const MAX_ATTEMPTS = 3;

@Injectable()
export class QuestionTx {
  constructor(private readonly commands: QuestionCommandPort) {}

  @Transactional()
  async assignToday(
    coupleId: string,
    assignedOn: string,
  ): Promise<AssignedQuestion> {
    for (let attempt = 0; attempt < MAX_ATTEMPTS; attempt++) {
      const assigned = await this.commands.findAssigned(coupleId, assignedOn);
      if (assigned) return assigned;
      const previous = await this.commands.findLatestAssigned(coupleId);
      const next = await this.commands.findNextQuestion(previous?.seq ?? null);
      if (!next) throw new QuestionNotAvailable();
      const assignment = QuestionAssignment.assignNext({
        id: randomUUID(),
        coupleId,
        assignedOn,
        previous,
        next,
      });
      if (await this.commands.insertIfAbsent(assignment))
        return {
          id: assignment.id,
          number: assignment.number,
          content: next.content,
        };
    }
    throw new Error('오늘의 질문 배정이 동시 요청과 계속 충돌합니다.');
  }
}
