export type QuestionMember = { coupleId: string | null };
export type AnswerState = { myAnswered: boolean; partnerAnswered: boolean };

export abstract class QuestionQueryPort {
  /** 사용자가 없으면 null, 커플이 연결되지 않았으면 coupleId가 null이다. */
  abstract findMember(userId: string): Promise<QuestionMember | null>;
  abstract findAnswerState(
    coupleQuestionId: string,
    userId: string,
  ): Promise<AnswerState>;
}
