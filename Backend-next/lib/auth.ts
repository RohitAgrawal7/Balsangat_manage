import { createHmac, timingSafeEqual } from 'node:crypto';
import { env } from './env';

interface TokenPayload {
  sub: string;
  exp: number;
}

const tokenTtlMs = 7 * 24 * 60 * 60 * 1000;

function username() {
  return env('AUTH_USERNAME', 'Balsangat2026');
}

function password() {
  return env('AUTH_PASSWORD');
}

function secret() {
  return env('AUTH_SECRET') || env('API_KEY') || 'student-mgmt-dev-secret-change-me';
}

function hmac(body: string) {
  return createHmac('sha256', secret()).update(body).digest('base64url');
}

function equalStrings(a: string, b: string) {
  const bufA = Buffer.from(a);
  const bufB = Buffer.from(b);
  if (bufA.length !== bufB.length) return false;
  return timingSafeEqual(bufA, bufB);
}

function sign(payload: TokenPayload) {
  const body = Buffer.from(JSON.stringify(payload), 'utf8').toString('base64url');
  return `${body}.${hmac(body)}`;
}

export function verifyToken(token: string | undefined): TokenPayload | null {
  if (!token) return null;
  const parts = token.split('.');
  if (parts.length !== 2) return null;
  const [body, sig] = parts;
  if (!equalStrings(sig, hmac(body))) return null;
  try {
    const payload = JSON.parse(Buffer.from(body, 'base64url').toString('utf8')) as TokenPayload;
    if (!payload?.sub || !payload?.exp || Date.now() > payload.exp) return null;
    return payload;
  } catch {
    return null;
  }
}

export function login(user: string, pass: string) {
  const userOk = equalStrings(user.trim(), username());
  const passOk = equalStrings(pass, password());
  if (!password() || !userOk || !passOk) {
    return null;
  }
  const exp = Date.now() + tokenTtlMs;
  return {
    token: sign({ sub: username(), exp }),
    expiresAt: new Date(exp).toISOString(),
    username: username(),
  };
}

/** Returns a 401 response when the caller is not signed in. Public routes skip this. */
export function assertAuth(req: Request): Response | null {
  const path = new URL(req.url).pathname;
  if (path === '/api/health' || path.endsWith('/api/health')) return null;
  if (req.method === 'POST' && (path === '/api/auth/login' || path.endsWith('/api/auth/login'))) {
    return null;
  }

  const authHeader = req.headers.get('authorization');
  if (authHeader?.startsWith('Bearer ') && verifyToken(authHeader.slice(7))) return null;

  const apiKey = env('API_KEY');
  if (apiKey && req.headers.get('x-api-key') === apiKey) return null;

  return Response.json(
    {
      statusCode: 401,
      message: 'Please sign in to continue',
      timestamp: new Date().toISOString(),
    },
    { status: 401 },
  );
}
