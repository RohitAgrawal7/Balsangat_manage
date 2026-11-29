import { json, route } from '@/lib/http';
import { restoreMonthFile } from '@/lib/trash';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const POST = route(async (req, ctx) => {
  const { id } = await ctx.params;
  return json(req, await restoreMonthFile(id));
});
