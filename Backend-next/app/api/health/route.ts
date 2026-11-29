import { json, route } from '@/lib/http';
import { query } from '@/lib/db';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const GET = route(async (req) => {
  let database: 'up' | 'down' = 'down';
  try {
    await query('SELECT 1');
    database = 'up';
  } catch {
    database = 'down';
  }
  const ok = database === 'up';
  return json(
    req,
    {
      status: ok ? 'ok' : 'degraded',
      database,
      uptime: process.uptime(),
      timestamp: new Date().toISOString(),
    },
    ok ? 200 : 200,
  );
}, { public: true });
