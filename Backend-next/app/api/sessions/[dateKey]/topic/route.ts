import { json, readJson, route } from '@/lib/http';
import { updateTopic } from '@/lib/sessions';
import { parseTopic } from '@/lib/validate';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const PATCH = route(async (req, ctx) => {
  const { dateKey } = await ctx.params;
  return json(req, await updateTopic(dateKey, parseTopic(await readJson(req))));
});
