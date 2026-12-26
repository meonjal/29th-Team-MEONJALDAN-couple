import { Module } from '@nestjs/common';
import { PersistenceModule } from '../app/persistence.module';
import { QuestionUseCase } from './application';
import { QuestionCommandPort } from './application/outbound/question-command.port';
import { QuestionQueryPort } from './application/outbound/question-query.port';
import { QuestionService } from './application/question.service';
import { QuestionTx } from './application/question.tx';
import { QuestionCommandAdapter } from './infra-persistence/command/question-command.adapter';
import { QuestionQueryAdapter } from './infra-persistence/query/question-query.adapter';
import { QuestionController } from './presentation/question.controller';

@Module({
  imports: [PersistenceModule],
  controllers: [QuestionController],
  providers: [
    QuestionTx,
    { provide: QuestionUseCase, useClass: QuestionService },
    { provide: QuestionCommandPort, useClass: QuestionCommandAdapter },
    { provide: QuestionQueryPort, useClass: QuestionQueryAdapter },
  ],
  exports: [QuestionUseCase],
})
export class QuestionModule {}
