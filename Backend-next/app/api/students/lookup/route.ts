import { json, route } from '@/lib/http';
import { lookupStudent } from '@/lib/students';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const GET = route(async (req) => {
  const url = new URL(req.url);
  return json(
    req,
    await lookupStudent(
      url.searchParams.get('name') ?? '',
      url.searchParams.get('phone') ?? undefined,
      url.searchParams.get('studentId') ?? undefined,
    ),
  );
});
