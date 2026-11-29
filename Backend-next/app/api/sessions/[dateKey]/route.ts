import { json, route } from '@/lib/http';
import { deleteSession, getByDateKey } from '@/lib/sessions';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const GET = route(async (req, ctx) => {
  const { dateKey } = await ctx.params;
  return json(req, await getByDateKey(dateKey));
});

export const DELETE = route(async (req, ctx) => {
  const { dateKey } = await ctx.params;
  return json(req, await deleteSession(dateKey));
});
