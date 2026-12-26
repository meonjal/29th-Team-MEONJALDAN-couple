import { GetTodayQuestionCommand } from './get-today-question.dto';
import { InvalidQuestionUser } from '../question.errors';

it('UUID 형식의 사용자 ID를 받는다', () => {
  const now = new Date('2026-12-27T00:00:00Z');
  const command = new GetTodayQuestionCommand(
    '6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f',
    now,
  );
  expect(command).toMatchObject({ now });
});

it.each(['', 'user-1', '6f1c2a4e-3b5d-4c7e-9f10'])(
  'UUID가 아닌 사용자 ID(%p)를 거절한다',
  (userId) => {
    expect(() => new GetTodayQuestionCommand(userId)).toThrow(
      InvalidQuestionUser,
    );
  },
);
