import { json, route } from '@/lib/http';
import { findAllStudents } from '@/lib/students';
import { getStudentListWithStats } from '@/lib/reports';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const GET = route(async (req) => {
  const url = new URL(req.url);
  if (url.searchParams.get('includeStats') === 'true') {
    return json(req, await getStudentListWithStats());
  }
  return json(req, await findAllStudents(url.searchParams.get('search') ?? undefined));
});
