import { json, route } from '@/lib/http';
import { listTrash } from '@/lib/trash';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const GET = route(async (req) => json(req, await listTrash()));
