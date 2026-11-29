import { json, route } from '@/lib/http';
import { getBootstrap } from '@/lib/bootstrap';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const GET = route(async (req) => json(req, await getBootstrap()));
