import { Controller, Get } from '@nestjs/common';
import { ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { HomeUseCase } from '../application';
import { GetHomeApiResponse } from './dto/get-home.response';

@ApiTags('home')
@Controller('home')
export class HomeController {
  constructor(private readonly home: HomeUseCase) {}

  @Get()
  @ApiOperation({
    summary: '홈 요약 조회',
    description:
      '홈 화면에 필요한 커플 이름, 함께한 일수(D+N), 미읽음 알림 개수, 캐릭터 에셋 키, 상대의 최신 미확인 소식 1건을 반환합니다. DB 및 인증 도입 전까지 임시 기본 데이터를 반환합니다.',
  })
  @ApiOkResponse({
    type: GetHomeApiResponse,
    description: '홈 요약 조회 성공',
    examples: {
      withHighlight: {
        summary: '최신 소식 말풍선이 있는 홈 응답',
        value: {
          data: {
            myName: '지민',
            partnerName: '서준',
            daysTogether: 128,
            unreadNotificationCount: 2,
            myCharacterAssetKey: 'character_me',
            partnerCharacterAssetKey: 'character_partner',
            latestHighlight: {
              type: 'DIARY',
              message: '서준님이 오늘의 일기를 남겼어요',
              ctaLabel: '읽기',
              targetId: 'diary-2026-12-20',
            },
          },
        },
      },
      withoutHighlight: {
        summary: '미확인 소식이 없는 홈 응답',
        value: {
          data: {
            myName: '지민',
            partnerName: '서준',
            daysTogether: 128,
            unreadNotificationCount: 0,
            myCharacterAssetKey: 'character_me',
            partnerCharacterAssetKey: 'character_partner',
            latestHighlight: null,
          },
        },
      },
    },
  })
  async getHome(): Promise<GetHomeApiResponse> {
    const summary = await this.home.get();
    return { data: summary };
  }
}
