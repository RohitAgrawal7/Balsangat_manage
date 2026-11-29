import { query, queryOne } from './db';
import { generateId } from './ids';
import { getSundayWeekNumber, parseDateKey, toDateKey } from './dates';
import { notFound } from './errors';
import { mapSession, type SessionRow } from './models';
import { getSessionByDateKey } from './bootstrap';
import { softDeleteSession } from './trash';

export async function findSessionByDate(sessionDate: string): Promise<SessionRow | null> {
  const row = await queryOne(`SELECT * FROM sessions WHERE session_date = $1`, [sessionDate]);
  return row ? mapSession(row) : null;
}

export async function ensureSession(dateInput: string): Promise<SessionRow> {
  const date = parseDateKey(dateInput.length === 10 ? dateInput : toDateKey(new Date(dateInput)));
  const sessionDate = toDateKey(date);
  const existing = await findSessionByDate(sessionDate);
  if (existing) return existing;

  const created = await queryOne(
    `INSERT INTO sessions (id, session_date, week_number, topic, created_at, updated_at)
     VALUES ($1, $2, $3, $4, NOW(), NOW())
     ON CONFLICT (session_date) DO NOTHING
     RETURNING *`,
    [
      generateId('sess'),
      sessionDate,
      getSundayWeekNumber(date),
      date.getDay() === 0 ? 'Sunday Session' : 'Attendance Session',
    ],
  );
  if (created) return mapSession(created);
  const again = await findSessionByDate(sessionDate);
  if (!again) throw new Error(`Could not create session for ${sessionDate}`);
  return again;
}

export async function setTopic(session: SessionRow, topic: string) {
  const row = await queryOne(
    `UPDATE sessions SET topic = $2, updated_at = NOW() WHERE id = $1 RETURNING *`,
    [session.id, topic.trim() || null],
  );
  return mapSession(row!);
}

export async function updateTopic(dateKey: string, topic: string) {
  const session = await ensureSession(dateKey);
  await setTopic(session, topic);
  return getSessionByDateKey(dateKey);
}

export async function getByDateKey(dateKey: string) {
  const session = await getSessionByDateKey(dateKey);
  if (!session) notFound(`Session not found for ${dateKey}`);
  return session;
}

export function deleteSession(dateKey: string) {
  return softDeleteSession(dateKey);
}

export async function listSessions(includeDeleted = false) {
  const sql = includeDeleted
    ? `SELECT * FROM sessions ORDER BY session_date ASC`
    : `SELECT * FROM sessions WHERE deleted_at IS NULL ORDER BY session_date ASC`;
  return (await query(sql)).map(mapSession);
}
