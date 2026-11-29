import { json, route } from '@/lib/http';
import { permanentlyDeleteMonthFile } from '@/lib/trash';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const DELETE = route(async (req, ctx) => {
  const { id } = await ctx.params;
  return json(req, await permanentlyDeleteMonthFile(id));
});