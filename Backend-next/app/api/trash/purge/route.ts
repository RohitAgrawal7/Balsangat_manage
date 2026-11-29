import { json, route } from '@/lib/http';
import { purgeExpired } from '@/lib/trash';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const DELETE = route(async (req) => json(req, await purgeExpired()));
