import { readFile } from 'fs/promises';
import { applyCors, intParam, route } from '@/lib/http';
import { getFileRecord } from '@/lib/files';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

export const GET = route(async (req, ctx) => {
  const { year, month, id } = await ctx.params;
  const { record, diskPath } = await getFileRecord(intParam(year), intParam(month), id);
  const data = await readFile(diskPath);
  return applyCors(
    req,
    new Response(data, {
      headers: {
        'Content-Type': record.mimeType,
        'Content-Disposition': `attachment; filename="${encodeURIComponent(record.originalName)}"`,
      },
    }),
  );
});
