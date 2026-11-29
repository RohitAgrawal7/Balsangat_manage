import { Pool, types as pgTypes } from 'pg';
import { env } from './env';

// Keep Postgres DATE columns as YYYY-MM-DD strings (same as the Nest API).
pgTypes.setTypeParser(pgTypes.builtins.DATE, (value: string) => value);

let pool: Pool | null = null;

function connectionString(databaseUrl: string) {
  return databaseUrl
    .replace(/([?&])sslmode=[^&]*/g, '$1')
    .replace(/[?&]$/, '')
    .replace(/\?&/, '?');
}

export function getPool() {
  if (pool) return pool;
  const databaseUrl = env('DATABASE_URL');
  if (!databaseUrl) {
    throw new Error(
      'DATABASE_URL is required. Set your Supabase Postgres connection string in Backend/.env',
    );
  }
  pool = new Pool({
    connectionString: connectionString(databaseUrl),
    ssl: { rejectUnauthorized: false },
    max: Number(env('DB_POOL_MAX', '5')),
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 15_000,
    keepAlive: true,
  });
  return pool;
}

export async function query<T extends Record<string, unknown> = Record<string, unknown>>(
  text: string,
  params: unknown[] = [],
): Promise<T[]> {
  const result = await getPool().query(text, params);
  return result.rows as T[];
}

export async function queryOne<T extends Record<string, unknown>>(
  text: string,
  params: unknown[] = [],
): Promise<T | null> {
  const rows = await query<T>(text, params);
  return rows[0] ?? null;
}
