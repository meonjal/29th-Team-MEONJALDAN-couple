import type { GetHomeResult } from './dto/get-home.dto';

export abstract class HomeUseCase {
  abstract get(): Promise<GetHomeResult>;
}
