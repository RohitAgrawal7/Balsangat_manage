import { json, readJson, route } from '@/lib/http';
import { saveAttendance } from '@/lib/attendance';
import { parseAttendance } from '@/lib/validate';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const POST = route(async (req) => {
  return json(req, await saveAttendance(parseAttendance(await readJson(req))));
});
