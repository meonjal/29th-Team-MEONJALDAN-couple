import { Module } from '@nestjs/common';

import { ApiCoreModule } from './api-core.module';
import type { ApiDefinition } from './create-app';

@Module({ imports: [ApiCoreModule] })
export class AdminApiModule {}

export const adminApi: ApiDefinition = {
  service: 'admin-api',
  root: { module: AdminApiModule },
};
