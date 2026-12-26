import type {
  GetTodayQuestionCommand,
  GetTodayQuestionResult,
} from './dto/get-today-question.dto';

export abstract class QuestionUseCase {
  /** 커플의 오늘 질문을 돌려준다. 아직 배정하지 않았으면 다음 순서의 질문을 배정한다. */
  abstract getToday(
    command: GetTodayQuestionCommand,
  ): Promise<GetTodayQuestionResult>;
}
