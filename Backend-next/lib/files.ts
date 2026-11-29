import { createReadStream, existsSync, mkdirSync, writeFileSync } from 'fs';
import { extname, join } from 'path';
import { randomUUID } from 'node:crypto';
import { query, queryOne } from './db';
import { env } from './env';
import { badRequest, notFound } from './errors';
import { mapFile } from './models';

const MAX_FILE_SIZE = 15 * 1024 * 1024;

function uploadRoot() {
  const root = env('UPLOAD_PATH', join(process.cwd(), 'uploads'));
  mkdirSync(root, { recursive: true });
  return root;
}

function monthDir(year: number, month: number) {
  return join(uploadRoot(), String(year), String(month));
}

function toDto(file: ReturnType<typeof mapFile>) {
  return {
    id: file.id,
    year: file.year,
    month: file.month,
    originalName: file.originalName,
    mimeType: file.mimeType,
    size: file.size,
    createdAt: file.createdAt.toISOString(),
  };
}

export async function listMonthFiles(year: number, month: number) {
  const rows = await query(
    `SELECT * FROM month_files WHERE year = $1 AND month = $2 AND deleted_at IS NULL ORDER BY created_at DESC`,
    [year, month],
  );
  return rows.map((row) => toDto(mapFile(row)));
}

export async function uploadMonthFile(year: number, month: number, file: File) {
  const buffer = Buffer.from(await file.arrayBuffer());
  if (!buffer.length) badRequest('No file provided');
  if (buffer.length > MAX_FILE_SIZE) badRequest('File exceeds 15 MB limit');

  const ext = extname(file.name) || '';
  const storedName = `${randomUUID().slice(0, 12)}${ext}`;
  const dir = monthDir(year, month);
  mkdirSync(dir, { recursive: true });
  writeFileSync(join(dir, storedName), buffer);

  const saved = await queryOne(
    `INSERT INTO month_files
      (id, year, month, original_name, stored_name, mime_type, size, created_at)
     VALUES ($1,$2,$3,$4,$5,$6,$7,NOW())
     RETURNING *`,
    [
      `mf_${randomUUID().slice(0, 8)}`,
      year,
      month,
      file.name,
      storedName,
      file.type || 'application/octet-stream',
      buffer.length,
    ],
  );
  return toDto(mapFile(saved!));
}

export async function getFileRecord(year: number, month: number, id: string) {
  const row = await queryOne(
    `SELECT * FROM month_files WHERE id = $1 AND year = $2 AND month = $3 AND deleted_at IS NULL`,
    [id, year, month],
  );
  if (!row) notFound('File not found');
  const record = mapFile(row);
  const diskPath = join(monthDir(year, month), record.storedName);
  if (!existsSync(diskPath)) notFound('File data missing on disk');
  return { record, diskPath };
}

export function readFileStream(diskPath: string) {
  return createReadStream(diskPath);
}

export async function deleteMonthFile(year: number, month: number, id: string) {
  const row = await queryOne(
    `SELECT * FROM month_files WHERE id = $1 AND year = $2 AND month = $3 AND deleted_at IS NULL`,
    [id, year, month],
  );
  if (!row) notFound('File not found');
  await query(`UPDATE month_files SET deleted_at = NOW() WHERE id = $1`, [id]);
  return { movedToTrash: true };
}
