import { query, queryOne } from './db';
import { parseDateKey, sessionLabel } from './dates';
import { mapFile, mapSession } from './models';
import { notFound } from './errors';

export const TRASH_RETENTION_DAYS = 30;

function expiresAt(deletedAt: Date) {
  const expires = new Date(deletedAt);
  expires.setDate(expires.getDate() + TRASH_RETENTION_DAYS);
  return expires;
}

function daysRemaining(deletedAt: Date) {
  const ms = expiresAt(deletedAt).getTime() - Date.now();
  return Math.max(0, Math.ceil(ms / (1000 * 60 * 60 * 24)));
}

export async function listTrash() {
  const [sessions, files] = await Promise.all([
    query(`SELECT * FROM sessions WHERE deleted_at IS NOT NULL ORDER BY deleted_at DESC`),
    query(`SELECT * FROM month_files WHERE deleted_at IS NOT NULL ORDER BY deleted_at DESC`),
  ]);

  const items = [
    ...sessions.map(mapSession).map((session) => {
      const date = parseDateKey(session.sessionDate);
      const deletedAt = session.deletedAt!;
      return {
        id: session.id,
        type: 'session' as const,
        label: `${sessionLabel(date)} — ${session.sessionDate}`,
        year: date.getFullYear(),
        month: date.getMonth() + 1,
        dateKey: session.sessionDate,
        deletedAt: deletedAt.toISOString(),
        expiresAt: expiresAt(deletedAt).toISOString(),
        daysRemaining: daysRemaining(deletedAt),
        detail: session.topic ?? undefined,
      };
    }),
    ...files.map(mapFile).map((file) => {
      const deletedAt = file.deletedAt!;
      return {
        id: file.id,
        type: 'month_file' as const,
        label: file.originalName,
        year: file.year,
        month: file.month,
        deletedAt: deletedAt.toISOString(),
        expiresAt: expiresAt(deletedAt).toISOString(),
        daysRemaining: daysRemaining(deletedAt),
        detail: `${file.year}-${String(file.month).padStart(2, '0')}`,
      };
    }),
  ];

  return items.sort((a, b) => new Date(b.deletedAt).getTime() - new Date(a.deletedAt).getTime());
}

export async function softDeleteSession(dateKey: string) {
  const row = await queryOne(`SELECT * FROM sessions WHERE session_date = $1`, [dateKey]);
  const session = row ? mapSession(row) : null;
  if (!session || session.deletedAt) notFound(`Session not found for ${dateKey}`);
  await query(`UPDATE sessions SET deleted_at = NOW(), updated_at = NOW() WHERE id = $1`, [session.id]);
  return { movedToTrash: true, dateKey };
}

export async function softDeleteMonth(year: number, month: number) {
  const prefix = `${year}-${String(month).padStart(2, '0')}-`;
  const sessions = (
    await query(
      `SELECT * FROM sessions WHERE session_date::text LIKE $1 AND deleted_at IS NULL`,
      [`${prefix}%`],
    )
  ).map(mapSession);
  const files = (
    await query(
      `SELECT * FROM month_files WHERE year = $1 AND month = $2 AND deleted_at IS NULL`,
      [year, month],
    )
  ).map(mapFile);

  if (sessions.length) {
    await query(
      `UPDATE sessions SET deleted_at = NOW(), updated_at = NOW() WHERE id = ANY($1::text[])`,
      [sessions.map((s) => s.id)],
    );
  }
  if (files.length) {
    await query(`UPDATE month_files SET deleted_at = NOW() WHERE id = ANY($1::text[])`, [
      files.map((f) => f.id),
    ]);
  }
  return { movedToTrash: true, sessions: sessions.length, files: files.length };
}

export async function restoreSession(dateKey: string) {
  const row = await queryOne(
    `SELECT * FROM sessions WHERE session_date = $1 AND deleted_at IS NOT NULL`,
    [dateKey],
  );
  if (!row) notFound('Session not found in bin');
  await query(`UPDATE sessions SET deleted_at = NULL, updated_at = NOW() WHERE id = $1`, [row.id]);
  return { restored: true, dateKey };
}

export async function restoreMonthFile(id: string) {
  const row = await queryOne(`SELECT * FROM month_files WHERE id = $1 AND deleted_at IS NOT NULL`, [id]);
  if (!row) notFound('File not found in bin');
  await query(`UPDATE month_files SET deleted_at = NULL WHERE id = $1`, [id]);
  return { restored: true, id };
}

export async function permanentlyDeleteSession(dateKey: string) {
  const row = await queryOne(
    `SELECT * FROM sessions WHERE session_date = $1 AND deleted_at IS NOT NULL`,
    [dateKey],
  );
  if (!row) notFound('Session not found in bin');
  const session = mapSession(row);
  await query(`DELETE FROM attendance_records WHERE session_id = $1`, [session.id]);
  await query(`DELETE FROM activities WHERE session_id = $1`, [session.id]);
  await query(`DELETE FROM sessions WHERE id = $1`, [session.id]);
  return { removed: true, dateKey };
}

export async function permanentlyDeleteMonthFile(id: string) {
  const row = await queryOne(`SELECT * FROM month_files WHERE id = $1 AND deleted_at IS NOT NULL`, [id]);
  if (!row) notFound('File not found in bin');
  await query(`DELETE FROM month_files WHERE id = $1`, [id]);
  return { removed: true, id };
}

export async function purgeExpired() {
  const cutoff = new Date();
  cutoff.setDate(cutoff.getDate() - TRASH_RETENTION_DAYS);
  const sessions = (await query(`SELECT * FROM sessions WHERE deleted_at < $1`, [cutoff])).map(mapSession);
  const files = (await query(`SELECT * FROM month_files WHERE deleted_at < $1`, [cutoff])).map(mapFile);

  for (const session of sessions) {
    await query(`DELETE FROM attendance_records WHERE session_id = $1`, [session.id]);
    await query(`DELETE FROM activities WHERE session_id = $1`, [session.id]);
    await query(`DELETE FROM sessions WHERE id = $1`, [session.id]);
  }
  if (files.length) {
    await query(`DELETE FROM month_files WHERE id = ANY($1::text[])`, [files.map((f) => f.id)]);
  }
  const total = sessions.length + files.length;
  if (total > 0) console.log(`Purged ${total} expired bin item(s)`);
  return { purged: total };
}
