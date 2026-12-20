import { Module } from '@nestjs/common';
import { HomeUseCase } from './application';
import { HomeService } from './application/home.service';
import { HomeQueryPort } from './application/outbound/home-query.port';
import { InMemoryHomeQueryAdapter } from './infra-persistence/query/in-memory-home-query.adapter';
import { HomeController } from './presentation/home.controller';

@Module({
  controllers: [HomeController],
  providers: [
    { provide: HomeUseCase, useClass: HomeService },
    { provide: HomeQueryPort, useClass: InMemoryHomeQueryAdapter },
  ],
  exports: [HomeUseCase],
})
export class HomeModule {}
