import { Module } from '@nestjs/common';
import { PersistenceModule } from '../app/persistence.module';
import { EmotionUseCase } from './application';
import { EmotionService } from './application/emotion.service';
import { EmotionTx } from './application/emotion.tx';
import { EmotionCommandPort } from './application/outbound/emotion-command.port';
import { EmotionQueryPort } from './application/outbound/emotion-query.port';
import { EmotionCommandAdapter } from './infra-persistence/command/emotion-command.adapter';
import { EmotionQueryAdapter } from './infra-persistence/query/emotion-query.adapter';
import { EmotionController } from './presentation/emotion.controller';

@Module({
  imports: [PersistenceModule],
  controllers: [EmotionController],
  providers: [
    EmotionTx,
    { provide: EmotionUseCase, useClass: EmotionService },
    { provide: EmotionCommandPort, useClass: EmotionCommandAdapter },
    { provide: EmotionQueryPort, useClass: EmotionQueryAdapter },
  ],
  exports: [EmotionUseCase],
})
export class EmotionModule {}
