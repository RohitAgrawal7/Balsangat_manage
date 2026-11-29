import { json, route } from '@/lib/http';
import { verifyToken } from '@/lib/auth';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const GET = route(async (req) => {
  const authorization = req.headers.get('authorization') ?? undefined;
  const token = authorization?.startsWith('Bearer ') ? authorization.slice(7) : undefined;
  const payload = verifyToken(token);
  if (!payload) {
    const { jsonError } = await import('@/lib/http');
    return jsonError(req, 401, 'Not signed in');
  }
  return json(req, {
    authenticated: true,
    username: payload.sub,
    expiresAt: new Date(payload.exp).toISOString(),
  });
});
