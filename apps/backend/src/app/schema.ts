import { sql } from 'drizzle-orm';
import { pgTable, check, text, uuid } from 'drizzle-orm/pg-core';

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
