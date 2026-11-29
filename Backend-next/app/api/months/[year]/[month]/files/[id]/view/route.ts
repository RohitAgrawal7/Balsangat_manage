import { readFile } from 'fs/promises';
import { applyCors, intParam, route } from '@/lib/http';
import { getFileRecord } from '@/lib/files';

export const dynamic = 'force-dynamic';
export const runtime = 'nodejs';

async function send(req: Request, year: number, month: number, id: string, download: boolean) {
  const { record, diskPath } = await getFileRecord(year, month, id);
  const data = await readFile(diskPath);
  const disposition = download ? 'attachment' : 'inline';
  return applyCors(
    req,
    new Response(data, {
      headers: {
        'Content-Type': record.mimeType,
        'Content-Disposition': `${disposition}; filename="${encodeURIComponent(record.originalName)}"`,
      },
    }),
  );
}

export const GET = route(async (req, ctx) => {
  const { year, month, id } = await ctx.params;
  return send(req, intParam(year), intParam(month), id, false);
});
