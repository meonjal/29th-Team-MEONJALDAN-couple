import { Test } from '@nestjs/testing';
import {
  GetTodayQuestionCommand,
  QuestionCoupleNotFound,
  QuestionUseCase,
  QuestionUserNotFound,
} from './index';
import type { QuestionQueryPort } from './outbound/question-query.port';
import { QuestionQueryPort as QueryToken } from './outbound/question-query.port';
import { QuestionService } from './question.service';
import { QuestionTx } from './question.tx';

const USER = '6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f';

describe('QuestionService 오늘의 질문 조회', () => {
  const assigned = {
    id: 'cq-1',
    number: 23,
    content: '오늘 가장 고마웠던 일은?',
  };

  async function createService(
    queries: Partial<QuestionQueryPort>,
    assignToday = jest.fn().mockResolvedValue(assigned),
  ) {
    const module = await Test.createTestingModule({
      providers: [
        { provide: QuestionUseCase, useClass: QuestionService },
        {
          provide: QueryToken,
          useValue: {
            findAnswerState: async () => ({
              myAnswered: false,
              partnerAnswered: false,
            }),
            ...queries,
          },
        },
        { provide: QuestionTx, useValue: { assignToday } },
      ],
    }).compile();
    return module.get(QuestionUseCase);
  }

  it.each([
    [false, false],
    [false, true],
    [true, false],
    [true, true],
  ])(
    '배정한 질문과 답변 상태(내 답변 %s, 상대 답변 %s)를 합친다',
    async (myAnswered, partnerAnswered) => {
      const service = await createService({
        findMember: async () => ({ coupleId: 'couple-1' }),
        findAnswerState: async (id, userId) => {
          expect({ id, userId }).toEqual({ id: 'cq-1', userId: USER });
          return { myAnswered, partnerAnswered };
        },
      });
      await expect(
        service.getToday(new GetTodayQuestionCommand(USER)),
      ).resolves.toEqual({
        number: 23,
        content: assigned.content,
        myAnswered,
        partnerAnswered,
      });
    },
  );

  it('KST 날짜로 배정을 요청한다', async () => {
    const assignToday = jest.fn().mockResolvedValue(assigned);
    const service = await createService(
      { findMember: async () => ({ coupleId: 'couple-1' }) },
      assignToday,
    );
    await service.getToday(
      new GetTodayQuestionCommand(USER, new Date('2026-12-27T15:30:00Z')),
    );
    expect(assignToday).toHaveBeenCalledWith('couple-1', '2026-12-28');
  });

  it('없는 사용자는 QuestionUserNotFound', async () => {
    const assignToday = jest.fn();
    const service = await createService(
      { findMember: async () => null },
      assignToday,
    );
    await expect(
      service.getToday(new GetTodayQuestionCommand(USER)),
    ).rejects.toThrow(QuestionUserNotFound);
    expect(assignToday).not.toHaveBeenCalled();
  });

  it('커플이 없는 사용자는 QuestionCoupleNotFound', async () => {
    const service = await createService({
      findMember: async () => ({ coupleId: null }),
    });
    await expect(
      service.getToday(new GetTodayQuestionCommand(USER)),
    ).rejects.toThrow(QuestionCoupleNotFound);
  });
});
