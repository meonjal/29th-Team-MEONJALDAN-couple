import { sql } from 'drizzle-orm';
import {
  pgTable,
  bigint,
  check,
  date,
  index,
  primaryKey,
  text,
  timestamp,
  unique,
  uuid,
} from 'drizzle-orm/pg-core';

export const samples = pgTable(
  'samples',
  {
    id: uuid().primaryKey(),
    name: text().notNull(),
  },
  (t) => [
    check('samples_name_check', sql`length(${t.name}) <= 100`),
    check('samples_name_check1', sql`length(trim(${t.name})) > 0`),
  ],
);

// 로그인 전 임시 식별용 최소 테이블이다(ADR 0008). 시드로만 채우므로 외래 키와 보조 인덱스를 두지 않는다.
// squawk가 새 테이블의 외래 키·인덱스 추가를 막기 때문이다. 로그인·커플 연결 이슈에서 정식 스키마로 바꾼다.
export const couples = pgTable('couples', {
  id: uuid().primaryKey(),
});

export const users = pgTable(
  'users',
  {
    id: uuid().primaryKey(),
    coupleId: uuid('couple_id'),
    name: text().notNull(),
  },
  (t) => [check('users_name_check', sql`length(trim(${t.name})) > 0`)],
);

export const questions = pgTable(
  'questions',
  {
    id: uuid().primaryKey(),
    seq: bigint({ mode: 'number' }).notNull(),
    content: text().notNull(),
  },
  (t) => [
    unique('questions_seq_key').on(t.seq),
    check('questions_seq_check', sql`${t.seq} > 0`),
    check('questions_content_check', sql`length(trim(${t.content})) > 0`),
  ],
);

export const coupleQuestions = pgTable(
  'couple_questions',
  {
    id: uuid().primaryKey(),
    coupleId: uuid('couple_id').notNull(),
    number: bigint({ mode: 'number' }).notNull(),
    questionId: uuid('question_id').notNull(),
    assignedOn: date('assigned_on', { mode: 'string' }).notNull(),
  },
  (t) => [
    unique('couple_questions_couple_id_assigned_on_key').on(
      t.coupleId,
      t.assignedOn,
    ),
    unique('couple_questions_couple_id_number_key').on(t.coupleId, t.number),
    check('couple_questions_number_check', sql`${t.number} > 0`),
  ],
);

export const questionAnswers = pgTable(
  'question_answers',
  {
    coupleQuestionId: uuid('couple_question_id').notNull(),
    userId: uuid('user_id').notNull(),
  },
  (t) => [
    primaryKey({
      name: 'question_answers_pkey',
      columns: [t.coupleQuestionId, t.userId],
    }),
  ],
);

export const emotions = pgTable(
  'emotions',
  {
    id: uuid().primaryKey(),
    coupleId: uuid('couple_id').notNull(),
    senderId: uuid('sender_id').notNull(),
    receiverId: uuid('receiver_id').notNull(),
    type: text().notNull(),
    replyToId: uuid('reply_to_id'),
    createdAt: timestamp('created_at', { withTimezone: true })
      .notNull()
      .defaultNow(),
    readAt: timestamp('read_at', { withTimezone: true }),
  },
  (t) => [
    check(
      'emotions_type_check',
      sql`${t.type} IN ('LOVE', 'MISS_YOU', 'SORRY', 'UPSET')`,
    ),
    index('emotions_couple_receiver_created_at_idx').on(
      t.coupleId,
      t.receiverId,
      t.createdAt.desc(),
    ),
    index('emotions_couple_sender_created_at_idx').on(
      t.coupleId,
      t.senderId,
      t.createdAt.desc(),
    ),
  ],
);
