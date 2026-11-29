import { query } from './db';
import { parseDateKey, toDateKey } from './dates';
import {
  mapActivity,
  mapAttendance,
  mapSession,
  mapStudent,
  toStudentDto,
  type ActivityRow,
  type AttendanceRow,
  type SessionRow,
  type Student,
} from './models';

export interface SessionTree {
  weekNumber: number;
  date: string;
  topic?: string;
  attendance: {
    student: ReturnType<typeof toStudentDto>;
    status: string;
    notes?: string;
  }[];
  activities: {
    id: string;
    title: string;
    description: string;
    category: string;
    durationMinutes?: number;
  }[];
}

export async function getBootstrap() {
  const [studentRows, sessionRows, recordRows, activityRows] = await Promise.all([
    query(`SELECT * FROM students ORDER BY name ASC`),
    query(`SELECT * FROM sessions WHERE deleted_at IS NULL ORDER BY session_date ASC`),
    query(`SELECT * FROM attendance_records`),
    query(`SELECT * FROM activities`),
  ]);

  const students = studentRows.map(mapStudent);
  const sessions = sessionRows.map(mapSession);
  const records = recordRows.map(mapAttendance);
  const activities = activityRows.map(mapActivity);
  const studentMap = new Map(students.map((s) => [s.id, s]));

  return {
    students: students.map(toStudentDto),
    years: buildYearTree(sessions, records, activities, studentMap),
  };
}

function buildYearTree(
  sessions: SessionRow[],
  records: AttendanceRow[],
  activities: ActivityRow[],
  studentMap: Map<string, Student>,
) {
  if (sessions.length === 0) return [];

  const recordsBySession = new Map<string, AttendanceRow[]>();
  for (const record of records) {
    const list = recordsBySession.get(record.sessionId) ?? [];
    list.push(record);
    recordsBySession.set(record.sessionId, list);
  }

  const activitiesBySession = new Map<string, ActivityRow[]>();
  for (const activity of activities) {
    const list = activitiesBySession.get(activity.sessionId) ?? [];
    list.push(activity);
    activitiesBySession.set(activity.sessionId, list);
  }

  const yearMap = new Map<number, Map<number, SessionTree[]>>();

  for (const session of sessions) {
    const dateKey = toDateKey(session.sessionDate);
    const date = parseDateKey(dateKey);
    const year = date.getFullYear();
    const month = date.getMonth() + 1;
    if (!yearMap.has(year)) yearMap.set(year, new Map());
    const monthMap = yearMap.get(year)!;
    if (!monthMap.has(month)) monthMap.set(month, []);

    monthMap.get(month)!.push({
      weekNumber: session.weekNumber,
      date: dateKey,
      topic: session.topic ?? undefined,
      attendance: (recordsBySession.get(session.id) ?? [])
        .map((record) => {
          const student = studentMap.get(record.studentId);
          if (!student) return null;
          return {
            student: toStudentDto(student),
            status: record.status,
            notes: record.notes ?? undefined,
          };
        })
        .filter((row): row is NonNullable<typeof row> => row != null),
      activities: (activitiesBySession.get(session.id) ?? []).map((activity) => ({
        id: activity.id,
        title: activity.title,
        description: activity.description,
        category: activity.category,
        durationMinutes: activity.durationMinutes ?? undefined,
      })),
    });
  }

  return Array.from(yearMap.entries())
    .sort(([a], [b]) => b - a)
    .map(([year, monthMap]) => ({
      year,
      months: Array.from(monthMap.entries())
        .sort(([a], [b]) => a - b)
        .map(([month, sundays]) => ({
          month,
          year,
          sundays: sundays.sort((a, b) => a.date.localeCompare(b.date)),
        })),
    }));
}

export async function getSessionByDateKey(dateKey: string): Promise<SessionTree | null> {
  const row = await query(`SELECT * FROM sessions WHERE session_date = $1 AND deleted_at IS NULL`, [
    dateKey,
  ]);
  const session = row[0] ? mapSession(row[0]) : null;
  if (!session) return null;

  const [recordRows, activityRows] = await Promise.all([
    query(`SELECT * FROM attendance_records WHERE session_id = $1`, [session.id]),
    query(`SELECT * FROM activities WHERE session_id = $1`, [session.id]),
  ]);
  const records = recordRows.map(mapAttendance);
  const activities = activityRows.map(mapActivity);
  const studentIds = [...new Set(records.map((r) => r.studentId))];
  const students =
    studentIds.length === 0
      ? []
      : (await query(`SELECT * FROM students WHERE id = ANY($1::text[])`, [studentIds])).map(mapStudent);
  const studentMap = new Map(students.map((s) => [s.id, s]));

  return {
    weekNumber: session.weekNumber,
    date: toDateKey(session.sessionDate),
    topic: session.topic ?? undefined,
    attendance: records
      .map((record) => {
        const student = studentMap.get(record.studentId);
        if (!student) return null;
        return {
          student: toStudentDto(student),
          status: record.status,
          notes: record.notes ?? undefined,
        };
      })
      .filter((row): row is NonNullable<typeof row> => row != null),
    activities: activities.map((activity) => ({
      id: activity.id,
      title: activity.title,
      description: activity.description,
      category: activity.category,
      durationMinutes: activity.durationMinutes ?? undefined,
    })),
  };
}
