import { json, route } from '@/lib/http';
import { getStudentReport } from '@/lib/reports';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const GET = route(async (req, ctx) => {
  const { id } = await ctx.params;
  const url = new URL(req.url);
  const scope = url.searchParams.get('scope') ?? 'all';
  const year = url.searchParams.get('year');
  const month = url.searchParams.get('month');
  const date = url.searchParams.get('date');
  const scopeLabel = url.searchParams.get('scopeLabel') ?? 'All Time';

  let reportScope: Parameters<typeof getStudentReport>[1];
  if (scope === 'year' && year) reportScope = { type: 'year', year: Number(year) };
  else if (scope === 'month' && year && month) {
    reportScope = { type: 'month', year: Number(year), month: Number(month) };
  } else if (scope === 'session' && year && month && date) {
    reportScope = { type: 'session', year: Number(year), month: Number(month), date };
  } else reportScope = { type: 'all' };

  return json(req, await getStudentReport(id, reportScope, scopeLabel));
});
