import type {
  EmotionItemDto,
  GetLatestEmotionCommand,
  GetLatestEmotionResult,
  ReadEmotionCommand,
  SendEmotionCommand,
} from './dto/emotion.dto';

export abstract class EmotionUseCase {
  /** 커플의 최신 수신(24시간 이내)·발신 감정을 돌려준다. */
  abstract getLatest(
    command: GetLatestEmotionCommand,
  ): Promise<GetLatestEmotionResult>;

  /** 상대방에게 마음을 보내거나 받은 마음에 답장한다. */
  abstract send(command: SendEmotionCommand): Promise<EmotionItemDto>;

  /** 수신한 감정을 확인(읽음) 처리한다. */
  abstract markRead(command: ReadEmotionCommand): Promise<EmotionItemDto>;
}
