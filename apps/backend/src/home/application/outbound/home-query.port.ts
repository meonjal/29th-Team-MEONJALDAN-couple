import type { HomeSummary } from '../../domain/home-summary';

export abstract class HomeQueryPort {
  abstract findCurrent(): Promise<HomeSummary>;
}
