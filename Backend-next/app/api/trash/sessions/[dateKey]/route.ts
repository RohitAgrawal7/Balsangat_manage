import { json, route } from '@/lib/http';
import { permanentlyDeleteSession } from '@/lib/trash';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const DELETE = route(async (req, ctx) => {
  const { dateKey } = await ctx.params;
  return json(req, await permanentlyDeleteSession(dateKey));
});
