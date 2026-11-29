import { json, readJson, route } from '@/lib/http';
import { saveActivity } from '@/lib/activities';
import { parseActivity } from '@/lib/validate';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const POST = route(async (req, ctx) => {
  const { dateKey } = await ctx.params;
  return json(req, await saveActivity(dateKey, parseActivity(await readJson(req))));
});
