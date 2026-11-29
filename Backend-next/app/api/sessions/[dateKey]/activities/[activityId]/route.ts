import { json, route } from '@/lib/http';
import { deleteActivity } from '@/lib/activities';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const DELETE = route(async (req, ctx) => {
  const { dateKey, activityId } = await ctx.params;
  return json(req, await deleteActivity(dateKey, activityId));
});
