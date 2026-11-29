import { json, readJson, route } from '@/lib/http';
import { deleteAttendance, patchAttendance } from '@/lib/attendance';
import { parsePatchAttendance } from '@/lib/validate';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const PATCH = route(async (req, ctx) => {
  const { dateKey, studentId } = await ctx.params;
  return json(req, await patchAttendance(dateKey, studentId, parsePatchAttendance(await readJson(req))));
});

export const DELETE = route(async (req, ctx) => {
  const { dateKey, studentId } = await ctx.params;
  return json(req, await deleteAttendance(dateKey, studentId));
});
