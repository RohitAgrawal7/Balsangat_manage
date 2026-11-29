import { query, queryOne } from './db';
import { generateId } from './ids';
import { mapActivity } from './models';
import { ensureSession } from './sessions';
import { notFound } from './errors';

function toDto(activity: ReturnType<typeof mapActivity>) {
  return {
    id: activity.id,
    title: activity.title,
    description: activity.description,
    category: activity.category,
    durationMinutes: activity.durationMinutes ?? undefined,
  };
}

export async function saveActivity(
  dateKey: string,
  dto: {
    id?: string | null;
    title: string;
    description: string;
    category: string;
    durationMinutes?: number | null;
  },
) {
  const session = await ensureSession(dateKey);
  if (dto.id) {
    const existing = await queryOne(
      `SELECT * FROM activities WHERE id = $1 AND session_id = $2`,
      [dto.id, session.id],
    );
    if (existing) {
      const saved = await queryOne(
        `UPDATE activities SET title=$2, description=$3, category=$4, duration_minutes=$5 WHERE id=$1 RETURNING *`,
        [dto.id, dto.title.trim(), dto.description.trim(), dto.category.trim(), dto.durationMinutes ?? null],
      );
      return toDto(mapActivity(saved!));
    }
  }
  const created = await queryOne(
    `INSERT INTO activities (id, session_id, title, description, category, duration_minutes)
     VALUES ($1,$2,$3,$4,$5,$6) RETURNING *`,
    [
      generateId('act'),
      session.id,
      dto.title.trim(),
      dto.description.trim(),
      dto.category.trim(),
      dto.durationMinutes ?? null,
    ],
  );
  return toDto(mapActivity(created!));
}

export async function deleteActivity(dateKey: string, activityId: string) {
  const session = await ensureSession(dateKey);
  const activity = await queryOne(`SELECT * FROM activities WHERE id = $1 AND session_id = $2`, [
    activityId,
    session.id,
  ]);
  if (!activity) notFound('Activity not found');
  await query(`DELETE FROM activities WHERE id = $1`, [activityId]);
  return { removed: true };
}
