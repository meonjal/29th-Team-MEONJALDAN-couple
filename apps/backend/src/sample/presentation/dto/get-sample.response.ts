import { ApiResponse } from '../../../app/http/success-response';
import { ApiProperty, ApiSchema } from '@nestjs/swagger';

@ApiSchema({ description: '조회한 샘플' })
export class GetSampleResponse {
  @ApiProperty({ format: 'uuid', description: '서버에서 발급한 샘플 식별자' })
  id!: string;

  @ApiProperty({ example: '첫 데이트', description: '샘플 이름' })
  name!: string;
}

@ApiSchema({ description: '샘플 조회 결과' })
export class GetSampleApiResponse extends ApiResponse(GetSampleResponse) {}
