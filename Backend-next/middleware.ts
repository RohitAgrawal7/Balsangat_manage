import { NextResponse } from 'next/server';
import type { NextRequest } from 'next/server';

function allowedOrigin(req: NextRequest) {
  const allowed = (process.env.CORS_ORIGIN || 'http://localhost:5173')
    .split(',')
    .map((item) => item.trim())
    .filter(Boolean);
  const origin = req.headers.get('origin');
  if (origin && allowed.includes(origin)) return origin;
  return null;
}

export function middleware(req: NextRequest) {
  const origin = allowedOrigin(req);
  if (req.method === 'OPTIONS') {
    const res = new NextResponse(null, { status: 204 });
    if (origin) {
      res.headers.set('Access-Control-Allow-Origin', origin);
      res.headers.set('Access-Control-Allow-Credentials', 'true');
      res.headers.set('Vary', 'Origin');
    }
    res.headers.set('Access-Control-Allow-Methods', 'GET,POST,PATCH,DELETE,OPTIONS');
    res.headers.set('Access-Control-Allow-Headers', 'Content-Type, Authorization, x-api-key');
    return res;
  }
  const res = NextResponse.next();
  if (origin) {
    res.headers.set('Access-Control-Allow-Origin', origin);
    res.headers.set('Access-Control-Allow-Credentials', 'true');
    res.headers.set('Vary', 'Origin');
  }
  return res;
}

export const config = { matcher: '/api/:path*' };
