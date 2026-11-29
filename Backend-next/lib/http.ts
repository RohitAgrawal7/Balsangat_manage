import { env } from './env';
import { badRequest, HttpError } from './errors';

export { badRequest, HttpError };

function corsOrigin(req: Request): string | null {
  const origin = req.headers.get('origin');
  const allowed = env('CORS_ORIGIN', 'http://localhost:5173')
    .split(',')
    .map((item) => item.trim())
    .filter(Boolean);
  if (origin && allowed.includes(origin)) return origin;
  return null;
}

export function applyCors(req: Request, res: Response) {
  const origin = corsOrigin(req);
  if (!origin) return res;
  const headers = new Headers(res.headers);
  headers.set('Access-Control-Allow-Origin', origin);
  headers.set('Access-Control-Allow-Credentials', 'true');
  headers.set('Vary', 'Origin');
  return new Response(res.body, { status: res.status, statusText: res.statusText, headers });
}

export function json(req: Request, data: unknown, status = 200) {
  return applyCors(req, Response.json(data, { status }));
}

export function jsonError(req: Request, status: number, message: string | string[]) {
  return json(req, { statusCode: status, message, timestamp: new Date().toISOString() }, status);
}

export function preflight(req: Request) {
  const origin = corsOrigin(req);
  const headers = new Headers();
  if (origin) {
    headers.set('Access-Control-Allow-Origin', origin);
    headers.set('Access-Control-Allow-Credentials', 'true');
    headers.set('Vary', 'Origin');
  }
  headers.set('Access-Control-Allow-Methods', 'GET,POST,PATCH,DELETE,OPTIONS');
  headers.set(
    'Access-Control-Allow-Headers',
    'Content-Type, Authorization, x-api-key',
  );
  headers.set('Access-Control-Max-Age', '86400');
  return new Response(null, { status: 204, headers });
}

type Handler = (req: Request, ctx: { params: Promise<Record<string, string>> }) => Promise<Response>;

let booted: Promise<void> | null = null;

function ensureBoot() {
  if (!booted) {
    booted = import('./boot')
      .then((mod) => mod.boot())
      .catch((error) => {
        booted = null;
        throw error;
      });
  }
  return booted;
}

type RouteContext = {
  params: Promise<Record<string, string | string[] | undefined>>;
};

export function route(fn: Handler, options?: { public?: boolean; boot?: boolean }) {
  return async function routeHandler(req: Request, ctx: RouteContext): Promise<Response> {
    if (req.method === 'OPTIONS') return preflight(req);
    try {
      if (options?.boot !== false) await ensureBoot();
      if (!options?.public) {
        const { assertAuth } = await import('./auth');
        const denied = assertAuth(req);
        if (denied) return applyCors(req, denied);
      }
      const raw = ctx?.params ? await ctx.params : {};
      const params: Record<string, string> = {};
      for (const [key, value] of Object.entries(raw ?? {})) {
        if (value == null) continue;
        params[key] = Array.isArray(value) ? String(value[0] ?? '') : String(value);
      }
      return await fn(req, { params: Promise.resolve(params) });
    } catch (error) {
      if (error instanceof HttpError) return jsonError(req, error.status, error.body);
      console.error(error);
      const path = new URL(req.url).pathname;
      const detail = error instanceof Error ? error.message : 'Internal server error';
      const message = path === '/api/health' || env('NODE_ENV', 'development') !== 'production'
        ? detail
        : 'Internal server error';
      return jsonError(req, 500, message);
    }
  };
}

export async function readJson(req: Request): Promise<Record<string, unknown>> {
  let body: unknown;
  try {
    body = await req.json();
  } catch {
    badRequest('Validation failed');
  }
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    badRequest('Validation failed');
  }
  return body as Record<string, unknown>;
}

export function intParam(value: string): number {
  if (!/^-?\d+$/.test(value)) {
    badRequest('Validation failed (numeric string is expected)');
  }
  return Number(value);
}
