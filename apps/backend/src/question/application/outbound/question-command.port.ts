import type { QuestionAssignment } from '../../domain/question-assignment';
import type {
  AssignedQuestionRef,
  QuestionCandidate,
} from '../../domain/question-assignment.props';

export type AssignedQuestion = { id: string; number: number; content: string };

export abstract class QuestionCommandPort {
  abstract findAssigned(
    coupleId: string,
    assignedOn: string,
  ): Promise<AssignedQuestion | null>;
  /** 가장 최근(번호가 가장 큰) 배정. 없으면 null. */
  abstract findLatestAssigned(
    coupleId: string,
  ): Promise<AssignedQuestionRef | null>;
  /** afterSeq보다 뒤 순서 중 가장 앞 질문. afterSeq가 null이면 첫 질문. */
  abstract findNextQuestion(
    afterSeq: number | null,
  ): Promise<QuestionCandidate | null>;
  /** 같은 날짜나 같은 번호의 배정이 이미 있으면 저장하지 않고 false를 돌려준다. */
  abstract insertIfAbsent(assignment: QuestionAssignment): Promise<boolean>;
}
