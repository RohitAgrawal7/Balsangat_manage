import { badRequest, intParam, json, route } from '@/lib/http';
import { listMonthFiles, uploadMonthFile } from '@/lib/files';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const GET = route(async (req, ctx) => {
  const { year, month } = await ctx.params;
  return json(req, await listMonthFiles(intParam(year), intParam(month)));
});

export const POST = route(async (req, ctx) => {
  const { year, month } = await ctx.params;
  const form = await req.formData();
  const file = form.get('file');
  if (!(file instanceof File)) badRequest('No file provided');
  return json(req, await uploadMonthFile(intParam(year), intParam(month), file));
});
