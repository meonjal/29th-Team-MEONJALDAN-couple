import { drizzle } from 'drizzle-orm/node-postgres';
import { migrate } from 'drizzle-orm/node-postgres/migrator';
import { fileURLToPath } from 'node:url';

const url = process.env.MIGRATION_DATABASE_URL;
if (!url) throw new Error('MIGRATION_DATABASE_URL이 필요합니다.');
const db = drizzle(url);
try {
  await migrate(db, {
    migrationsFolder: fileURLToPath(new URL('./migrations/', import.meta.url)),
  });
} finally {
  await db.$client.end();
}
