import { intParam, json, route } from '@/lib/http';
import { softDeleteMonth } from '@/lib/trash';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const DELETE = route(async (req, ctx) => {
  const { year, month } = await ctx.params;
  return json(req, await softDeleteMonth(intParam(year), intParam(month)));
});
