import { json, jsonError, readJson, route } from '@/lib/http';
import { login } from '@/lib/auth';
import { parseLogin } from '@/lib/validate';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const POST = route(async (req) => {
  const body = parseLogin(await readJson(req));
  const result = login(body.username, body.password);
  if (!result) return jsonError(req, 401, 'Invalid username or password');
  return json(req, result);
}, { public: true });
