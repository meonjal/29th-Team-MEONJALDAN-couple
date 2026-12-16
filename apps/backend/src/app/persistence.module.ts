import { ApiHttpException } from './http/error-response';
import {
  Injectable,
  Logger,
  Module,
  type CanActivate,
  type OnApplicationShutdown,
} from '@nestjs/common';
import { readFileSync } from 'node:fs';
import { sql } from 'drizzle-orm';
import { Pool } from 'pg';
import { drizzle, NodePgDatabase } from 'drizzle-orm/node-postgres';
import type { TransactionalAdapterDrizzleOrm } from '@nestjs-cls/transactional-adapter-drizzle-orm';

export type WriteAdapter = TransactionalAdapterDrizzleOrm<NodePgDatabase>;

function connect() {
  const file = process.env.PGPASSWORD_FILE;
  const password = process.env.OPENAPI_OUTPUT
    ? undefined
    : file
      ? readFileSync(file, 'utf8').trim()
      : process.env.PGPASSWORD;
  const port = process.env.OPENAPI_OUTPUT
    ? 5432
    : Number(process.env.PGPORT || '5432');
  if (!Number.isInteger(port) || port < 1 || port > 65535)
    throw new Error('PGPORT는 1부터 65535 사이의 정수여야 합니다.');
  const user = process.env.PGUSER || 'couple_svc';
  const database = process.env.PGDATABASE || 'couple';
  const pool = new Pool({
    host: process.env.PGHOST || 'postgres',
    port,
    database,
    user,
    password,
    max: 5,
    application_name: 'couple-backend',
    statement_timeout: 5000,
    connectionTimeoutMillis: 5000,
  });
  pool.on('error', () =>
    Logger.error('DB 유휴 연결이 종료됐습니다.', '데이터베이스 연결'),
  );
  return {
    client: drizzle(pool),
    user,
    database,
    configured: Boolean(password),
  };
}

@Injectable()
export class Database implements OnApplicationShutdown {
  private readonly connection = connect();
  readonly configured = this.connection.configured;
  readonly client = this.connection.client;

  async isReady() {
    if (!this.configured) return false;
    const {
      rows: [row],
    } = await this.client.execute<{ role: string; db: string }>(
      sql`select current_user as role, current_database() as db`,
    );
    return (
      row?.role === this.connection.user && row.db === this.connection.database
    );
  }

  async onApplicationShutdown() {
    await this.client.$client.end();
  }
}

@Injectable()
export class DatabaseGuard implements CanActivate {
  constructor(private readonly database: Database) {}

  canActivate(): boolean {
    if (!this.database.configured)
      throw new ApiHttpException(
        503,
        'DATABASE_UNAVAILABLE',
        'DB 연결이 필요합니다.',
      );
    return true;
  }
}

@Module({
  providers: [
    Database,
    {
      provide: NodePgDatabase,
      inject: [Database],
      useFactory: (db: Database) => db.client,
    },
  ],
  exports: [Database, NodePgDatabase],
})
export class PersistenceModule {}
