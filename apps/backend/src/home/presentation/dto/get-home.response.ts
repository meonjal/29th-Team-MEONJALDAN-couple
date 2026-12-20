import {
  ApiExtraModels,
  ApiProperty,
  ApiSchema,
  getSchemaPath,
} from '@nestjs/swagger';
import { ApiResponse } from '../../../app/http/success-response';

@ApiSchema({ description: '상대의 최신 미확인 소식 말풍선 항목' })
export class HomeHighlightResponse {
  @ApiProperty({
    enum: ['DIARY', 'HEART'],
    example: 'DIARY',
    description: '소식 유형 (DIARY: 일기, HEART: 마음 보내기)',
  })
  type!: 'DIARY' | 'HEART';

  @ApiProperty({
    example: '서준님이 오늘의 일기를 남겼어요',
    description: '말풍선에 표시할 안내 문구',
  })
  message!: string;

  @ApiProperty({
    example: '읽기',
    description: '말풍선 바로가기 버튼 라벨',
  })
  ctaLabel!: string;

  @ApiProperty({
    example: 'diary-2026-12-20',
    description: '바로가기 진입 대상 식별자',
  })
  targetId!: string;
}

@ApiExtraModels(HomeHighlightResponse)
@ApiSchema({ description: '홈 화면 요약 정보' })
export class GetHomeResponse {
  @ApiProperty({ example: '지민', description: '내 닉네임' })
  myName!: string;

  @ApiProperty({ example: '서준', description: '상대방 닉네임' })
  partnerName!: string;

  @ApiProperty({
    type: 'integer',
    minimum: 1,
    example: 128,
    description: '함께한 일수 (D+N)',
  })
  daysTogether!: number;

  @ApiProperty({
    type: 'integer',
    minimum: 0,
    example: 2,
    description: '미읽음 알림 개수 (0이면 배지 미노출)',
  })
  unreadNotificationCount!: number;

  @ApiProperty({
    example: 'character_me',
    description: '내 메인 캐릭터 에셋 키',
  })
  myCharacterAssetKey!: string;

  @ApiProperty({
    example: 'character_partner',
    description: '상대 캐릭터 에셋 키',
  })
  partnerCharacterAssetKey!: string;

  @ApiProperty({
    oneOf: [{ $ref: getSchemaPath(HomeHighlightResponse) }, { type: 'null' }],
    description: '상대의 최신 미확인 소식 1건 (없으면 null)',
  })
  latestHighlight!: HomeHighlightResponse | null;
}

@ApiSchema({ description: '홈 요약 조회 결과' })
export class GetHomeApiResponse extends ApiResponse(GetHomeResponse) {}
