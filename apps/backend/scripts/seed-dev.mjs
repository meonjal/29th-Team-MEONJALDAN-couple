// 개발 DB에 커플 1쌍과 질문 몇 개를 넣는다(ADR 0008). 운영 DB에는 실행하지 않는다.
// 사용: PG* 환경 변수를 설정한 뒤 `pnpm nx run backend:db-seed-dev`
import { readFileSync } from 'node:fs';
import pg from 'pg';

if (process.env.NODE_ENV === 'production')
  throw new Error('운영 환경에서는 개발 시드를 넣지 않습니다.');

const client = new pg.Client({
  host: process.env.PGHOST || '127.0.0.1',
  port: Number(process.env.PGPORT || 5433),
  database: process.env.PGDATABASE || 'couple',
  user: process.env.PGUSER || 'postgres',
  password: process.env.PGPASSWORD,
  application_name: 'couple-dev-seed',
});
await client.connect();
try {
  await client.query(
    readFileSync(new URL('./seed-dev.sql', import.meta.url), 'utf8'),
  );
  console.log('개발 시드를 넣었습니다.');
} finally {
  await client.end();
}
