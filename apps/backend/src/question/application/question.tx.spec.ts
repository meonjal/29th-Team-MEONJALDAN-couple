import type { QuestionAssignment } from '../domain/question-assignment';
import { QuestionNotAvailable } from './inbound/question.errors';
import type {
  AssignedQuestion,
  QuestionCommandPort,
} from './outbound/question-command.port';
import { QuestionTx } from './question.tx';

// 배정 규칙만 본다. 트랜잭션 경계와 실제 unique 제약은 E2E에서 확인한다.
jest.mock('@nestjs-cls/transactional', () => ({
  Transactional: () => () => undefined,
}));

const COUPLE = 'couple-1';
const bank = [
  { id: 'q1', seq: 1, content: '첫 질문' },
  { id: 'q2', seq: 2, content: '두 번째 질문' },
  { id: 'q5', seq: 5, content: '다섯 번째 질문' },
];

class MemoryCommands implements QuestionCommandPort {
  rows: QuestionAssignment[] = [];
  /** insertIfAbsent 직전에 다른 요청이 먼저 저장한 것처럼 끼워 넣는다. */
  race?: (rows: QuestionAssignment[]) => void;

  async findAssigned(
    coupleId: string,
    assignedOn: string,
  ): Promise<AssignedQuestion | null> {
    const row = this.rows.find(
      (r) => r.coupleId === coupleId && r.assignedOn === assignedOn,
    );
    if (!row) return null;
    const question = bank.find((q) => q.id === row.questionId);
    return { id: row.id, number: row.number, content: question?.content ?? '' };
  }

  async findLatestAssigned(coupleId: string) {
    const latest = this.rows
      .filter((r) => r.coupleId === coupleId)
      .sort((a, b) => b.number - a.number)[0];
    if (!latest) return null;
    const seq = bank.find((q) => q.id === latest.questionId)?.seq ?? 0;
    return { number: latest.number, seq };
  }

  async findNextQuestion(afterSeq: number | null) {
    return bank.find((q) => afterSeq === null || q.seq > afterSeq) ?? null;
  }

  async insertIfAbsent(assignment: QuestionAssignment) {
    const race = this.race;
    this.race = undefined;
    race?.(this.rows);
    const taken = this.rows.some(
      (r) =>
        r.coupleId === assignment.coupleId &&
        (r.assignedOn === assignment.assignedOn ||
          r.number === assignment.number),
    );
    if (taken) return false;
    this.rows.push(assignment);
    return true;
  }
}

describe('QuestionTx 오늘의 질문 배정', () => {
  let commands: MemoryCommands;
  let tx: QuestionTx;

  beforeEach(() => {
    commands = new MemoryCommands();
    tx = new QuestionTx(commands);
  });

  it('첫 호출에서 1번으로 첫 질문을 배정한다', async () => {
    await expect(tx.assignToday(COUPLE, '2026-12-27')).resolves.toMatchObject({
      number: 1,
      content: '첫 질문',
    });
  });

  it('같은 날 여러 번 호출해도 같은 번호와 질문을 돌려준다', async () => {
    const first = await tx.assignToday(COUPLE, '2026-12-27');
    const again = await tx.assignToday(COUPLE, '2026-12-27');
    expect(again).toEqual(first);
    expect(commands.rows).toHaveLength(1);
  });

  it('다음 날 첫 호출에서 번호+1과 다음 순서 질문을 배정한다', async () => {
    await tx.assignToday(COUPLE, '2026-12-27');
    await tx.assignToday(COUPLE, '2026-12-28');
    await expect(tx.assignToday(COUPLE, '2026-12-29')).resolves.toMatchObject({
      number: 3,
      content: '다섯 번째 질문',
    });
  });

  it('커플마다 따로 번호를 센다', async () => {
    await tx.assignToday(COUPLE, '2026-12-27');
    await expect(
      tx.assignToday('couple-2', '2026-12-27'),
    ).resolves.toMatchObject({ number: 1, content: '첫 질문' });
  });

  it('남은 질문이 없으면 QuestionNotAvailable', async () => {
    for (const day of ['2026-12-27', '2026-12-28', '2026-12-29'])
      await tx.assignToday(COUPLE, day);
    await expect(tx.assignToday(COUPLE, '2026-12-30')).rejects.toThrow(
      QuestionNotAvailable,
    );
  });

  it('동시 요청이 먼저 배정했으면 그 배정을 돌려준다', async () => {
    const winner = {
      id: 'winner',
      coupleId: COUPLE,
      number: 1,
      questionId: 'q1',
      assignedOn: '2026-12-27',
    } as QuestionAssignment;
    commands.race = (rows) => rows.push(winner);
    await expect(tx.assignToday(COUPLE, '2026-12-27')).resolves.toEqual({
      id: 'winner',
      number: 1,
      content: '첫 질문',
    });
    expect(commands.rows).toEqual([winner]);
  });
});
