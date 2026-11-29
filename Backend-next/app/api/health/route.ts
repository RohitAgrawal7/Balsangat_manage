import { json, route } from '@/lib/http';
import { query } from '@/lib/db';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const GET = route(async (req) => {
  let database: 'up' | 'down' = 'down';
  let detail: string | undefined;
  try {
    await query('SELECT 1');
    database = 'up';
  } catch (error) {
    database = 'down';
    detail = error instanceof Error ? error.message : 'Database connection failed';
  }
  const ok = database === 'up';
  return json(req, {
    status: ok ? 'ok' : 'degraded',
    database,
    detail,
    uptime: process.uptime(),
    timestamp: new Date().toISOString(),
  });
}, { public: true, boot: false });
