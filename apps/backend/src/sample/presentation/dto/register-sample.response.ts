import { ApiResponse } from '../../../app/http/success-response';
import { ApiProperty, ApiSchema } from '@nestjs/swagger';

@ApiSchema({ description: '발급된 샘플 식별자' })
export class RegisterSampleResponse {
  @ApiProperty({ format: 'uuid', description: '서버에서 발급한 샘플 식별자' })
  id!: string;
}

@ApiSchema({ description: '샘플 등록 결과' })
export class RegisterSampleApiResponse extends ApiResponse(
  RegisterSampleResponse,
) {}
