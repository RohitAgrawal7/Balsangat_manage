import { json, readJson, route } from '@/lib/http';
import { removeStudent, updateStudent } from '@/lib/students';
import { parseStudentUpdate } from '@/lib/validate';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const PATCH = route(async (req, ctx) => {
  const { id } = await ctx.params;
  return json(req, await updateStudent(id, parseStudentUpdate(await readJson(req))));
});

export const DELETE = route(async (req, ctx) => {
  const { id } = await ctx.params;
  return json(req, await removeStudent(id));
});
