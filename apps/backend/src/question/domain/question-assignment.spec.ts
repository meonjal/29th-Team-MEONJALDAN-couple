import { QuestionAssignment } from './question-assignment';

describe('QuestionAssignment', () => {
  const base = {
    id: 'assignment-id',
    coupleId: 'couple-id',
    assignedOn: '2026-12-27',
  };
  const next = {
    id: 'question-2',
    seq: 2,
    content: '오늘 가장 웃겼던 순간은?',
  };

  it('첫 배정은 1번이다', () => {
    const assignment = QuestionAssignment.assignNext({
      ...base,
      previous: null,
      next,
    });
    expect(assignment).toMatchObject({ number: 1, questionId: 'question-2' });
  });

  it('직전 배정 다음 번호를 쓴다', () => {
    const assignment = QuestionAssignment.assignNext({
      ...base,
      previous: { number: 22, seq: 1 },
      next,
    });
    expect(assignment.number).toBe(23);
    expect(QuestionAssignment.reconstitute(assignment)).toEqual(assignment);
  });

  it('직전 질문보다 앞이거나 같은 순서의 질문은 배정하지 않는다', () => {
    expect(() =>
      QuestionAssignment.assignNext({
        ...base,
        previous: { number: 3, seq: 2 },
        next,
      }),
    ).toThrow();
  });

  it.each([
    { number: 0, assignedOn: '2026-12-27' },
    { number: 1.5, assignedOn: '2026-12-27' },
    { number: 1, assignedOn: '2026/12/27' },
  ])('잘못된 번호나 날짜로 복원하지 않는다 (%o)', (props) => {
    expect(() =>
      QuestionAssignment.reconstitute({
        id: 'a',
        coupleId: 'c',
        questionId: 'q',
        ...props,
      }),
    ).toThrow();
  });
});
