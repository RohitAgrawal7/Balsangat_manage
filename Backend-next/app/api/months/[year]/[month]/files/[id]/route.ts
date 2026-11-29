import { intParam, json, route } from '@/lib/http';
import { deleteMonthFile } from '@/lib/files';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const DELETE = route(async (req, ctx) => {
  const { year, month, id } = await ctx.params;
  return json(req, await deleteMonthFile(intParam(year), intParam(month), id));
});
