import { json, route } from '@/lib/http';
import { restoreSession } from '@/lib/trash';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const POST = route(async (req, ctx) => {
  const { dateKey } = await ctx.params;
  return json(req, await restoreSession(dateKey));
});
