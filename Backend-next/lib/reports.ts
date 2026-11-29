import { query, queryOne } from './db';
import { parseDateKey, sessionLabel } from './dates';
import { mapAttendance, mapStudent, toStudentDto } from './models';
import { notFound } from './errors';

type ReportScope =
  | { type: 'all' }
  | { type: 'year'; year: number }
  | { type: 'month'; year: number; month: number }
  | { type: 'session'; year: number; month: number; date: string };

function matchesScope(date: Date, scope: ReportScope) {
  if (scope.type === 'all') return true;
  if (scope.type === 'year') return date.getFullYear() === scope.year;
  if (scope.type === 'month') {
    return date.getFullYear() === scope.year && date.getMonth() + 1 === scope.month;
  }
  if (scope.type === 'session') {
    const key = `${scope.year}-${String(scope.month).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
    return scope.date === key || scope.date.startsWith(key);
  }
  return false;
}

export async function getStudentReport(studentId: string, scope: ReportScope, scopeLabel: string) {
  const studentRow = await queryOne(`SELECT * FROM students WHERE id = $1`, [studentId]);
  if (!studentRow) notFound('Student not found');
  const student = mapStudent(studentRow);
  const records = await query(
    `SELECT a.*, s.session_date, s.topic, s.id AS sess_id
     FROM attendance_records a
     JOIN sessions s ON s.id = a.session_id
     WHERE a.student_id = $1`,
    [studentId],
  );

  const days = records
    .map((row) => {
      const date = parseDateKey(String(row.session_date));
      return {
        date,
        year: date.getFullYear(),
        month: date.getMonth() + 1,
        topic: (row.topic as string | null) ?? undefined,
        status: String(row.status),
      };
    })
    .filter((day) => matchesScope(day.date, scope))
    .sort((a, b) => a.date.getTime() - b.date.getTime())
    .map((day) => ({
      date: day.date.toISOString(),
      year: day.year,
      month: day.month,
      label: sessionLabel(day.date),
      topic: day.topic,
      status: day.status,
    }));

  const present = days.filter((d) => d.status === 'present').length;
  const absent = days.filter((d) => d.status === 'absent').length;
  const late = days.filter((d) => d.status === 'late').length;
  const excused = days.filter((d) => d.status === 'excused').length;
  const cameDays = present + late;
  const totalDays = days.length;

  return {
    student: toStudentDto(student),
    scopeLabel,
    totalDays,
    present,
    absent,
    late,
    excused,
    cameDays,
    rate: totalDays === 0 ? 0 : (cameDays / totalDays) * 100,
    days,
  };
}

export async function getStudentListWithStats() {
  const students = (await query(`SELECT * FROM students ORDER BY name ASC`)).map(mapStudent);
  const records = (await query(`SELECT * FROM attendance_records`)).map(mapAttendance);
  return students.map((student) => {
    const studentRecords = records.filter((r) => r.studentId === student.id);
    const present = studentRecords.filter((r) => r.status === 'present').length;
    const absent = studentRecords.filter((r) => r.status === 'absent').length;
    const late = studentRecords.filter((r) => r.status === 'late').length;
    const excused = studentRecords.filter((r) => r.status === 'excused').length;
    const cameDays = present + late;
    const totalSessions = studentRecords.length;
    return {
      student: toStudentDto(student),
      totalSessions,
      present,
      absent,
      late,
      excused,
      cameDays,
      rate: totalSessions === 0 ? 0 : (cameDays / totalSessions) * 100,
    };
  });
}
