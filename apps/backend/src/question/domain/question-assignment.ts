import type {
  AssignNextQuestionProps,
  QuestionAssignmentProps,
} from './question-assignment.props';

const DATE = /^\d{4}-\d{2}-\d{2}$/;

/** 커플에게 하루 하나씩 정해진 순서대로 내는 질문 배정이다. */
export class QuestionAssignment {
  private constructor(
    public readonly id: string,
    public readonly coupleId: string,
    public readonly number: number,
    public readonly questionId: string,
    public readonly assignedOn: string,
  ) {
    if (!id || !coupleId || !questionId)
      throw new Error('배정 식별자, 커플, 질문이 필요합니다.');
    if (!Number.isSafeInteger(number) || number < 1)
      throw new Error('질문 번호는 1 이상의 정수여야 합니다.');
    if (!DATE.test(assignedOn))
      throw new Error('배정 날짜는 YYYY-MM-DD 형식이어야 합니다.');
  }

  /** 직전 배정 다음 번호로, 직전 질문보다 뒤 순서의 질문을 배정한다. */
  static assignNext({
    id,
    coupleId,
    assignedOn,
    previous,
    next,
  }: AssignNextQuestionProps): QuestionAssignment {
    if (previous && next.seq <= previous.seq)
      throw new Error('직전 질문보다 뒤 순서의 질문만 배정할 수 있습니다.');
    return new QuestionAssignment(
      id,
      coupleId,
      (previous?.number ?? 0) + 1,
      next.id,
      assignedOn,
    );
  }

  static reconstitute(props: QuestionAssignmentProps): QuestionAssignment {
    return new QuestionAssignment(
      props.id,
      props.coupleId,
      props.number,
      props.questionId,
      props.assignedOn,
    );
  }
}
