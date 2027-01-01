import { EmotionModule } from '../emotion/emotion.module';
import { QuestionModule } from '../question/question.module';
import { SampleModule } from '../sample/sample.module';
import { Module } from '@nestjs/common';

import { ApiCoreModule } from './api-core.module';
import type { ApiDefinition } from './create-app';

@Module({ imports: [ApiCoreModule, QuestionModule, EmotionModule] })
export class UserApiModule {}

export function userApi(includeSample = false): ApiDefinition {
  return {
    service: 'user-api',
    root: {
      module: UserApiModule,
      imports: includeSample ? [SampleModule] : [],
    },
  };
}
