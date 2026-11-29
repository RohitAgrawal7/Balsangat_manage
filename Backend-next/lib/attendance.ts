import { query, queryOne } from './db';
import { generateId } from './ids';
import { parseDateKey, toDateKey } from './dates';
import { mapStudent, normalizeStudentName, normalizedGender, toStudentDto } from './models';
import { upsertFromAttendance } from './students';
import { ensureSession, setTopic } from './sessions';
import { notFound } from './errors';

export async function saveAttendance(dto: {
  studentId?: string | null;
  name: string;
  phone?: string | null;
  address?: string | null;
  age?: number | null;
  grade?: string | null;
  gender?: string | null;
  sanchalanSewa?: string | null;
  stageSewa?: string | null;
  status?: string;
  topic?: string | null;
  date: string;
}) {
  const date = parseDateKey(dto.date.length === 10 ? dto.date : toDateKey(new Date(dto.date)));
  const dateKey = toDateKey(date);
  const session = await ensureSession(dateKey);
  if (dto.topic?.trim()) await setTopic(session, dto.topic);

  const student = await upsertFromAttendance({
    studentId: dto.studentId,
    name: dto.name,
    phone: dto.phone,
    address: dto.address,
    age: dto.age,
    grade: dto.grade,
    gender: dto.gender,
    sanchalanSewa: dto.sanchalanSewa,
    stageSewa: dto.stageSewa,
    idGenerator: () => generateId('s'),
  });

  const status = dto.status ?? 'present';
  let recordRow = await queryOne(
    `SELECT * FROM attendance_records WHERE session_id = $1 AND student_id = $2`,
    [session.id, student.id],
  );
  let isUpdate = Boolean(recordRow);

  if (!recordRow) {
    const named = await query(
      `SELECT a.*, s.name AS student_name
       FROM attendance_records a
       JOIN students s ON s.id = a.student_id
       WHERE a.session_id = $1`,
      [session.id],
    );
    const nameMatch = named.find(
      (row) => normalizeStudentName(String(row.student_name)) === normalizeStudentName(student.name),
    );
    if (nameMatch) {
      recordRow = nameMatch;
      isUpdate = true;
      student.id = String(nameMatch.student_id);
    }
  }

  if (recordRow) {
    await query(
      `UPDATE attendance_records SET status = $2, student_id = $3 WHERE id = $1`,
      [recordRow.id, status, student.id],
    );
  } else {
    await query(
      `INSERT INTO attendance_records (id, session_id, student_id, status) VALUES ($1,$2,$3,$4)`,
      [generateId('att'), session.id, student.id, status],
    );
  }

  return {
    year: date.getFullYear(),
    month: date.getMonth() + 1,
    dateKey,
    weekNumber: session.weekNumber,
    studentId: student.id,
    studentName: student.name,
    isUpdate,
  };
}

export async function patchAttendance(
  dateKey: string,
  studentId: string,
  dto: {
    name?: string | null;
    phone?: string | null;
    address?: string | null;
    grade?: string | null;
    age?: number | null;
    gender?: string | null;
    sanchalanSewa?: string | null;
    stageSewa?: string | null;
    status?: string;
  },
) {
  const session = await ensureSession(dateKey);
  const row = await queryOne(
    `SELECT a.*, s.id AS sid
     FROM attendance_records a
     JOIN students s ON s.id = a.student_id
     WHERE a.session_id = $1 AND a.student_id = $2`,
    [session.id, studentId],
  );
  if (!row) notFound('Attendance record not found');
  const studentRow = await queryOne(`SELECT * FROM students WHERE id = $1`, [studentId]);
  if (!studentRow) notFound('Attendance record not found');

  const student = mapStudent(studentRow);
  if (dto.name?.trim()) student.name = dto.name.trim();
  if (dto.phone !== undefined) student.phone = dto.phone?.trim() || null;
  if (dto.address !== undefined) student.address = dto.address?.trim() || null;
  if (dto.grade !== undefined) student.grade = dto.grade?.trim() || null;
  if (dto.age !== undefined) student.age = dto.age ?? null;
  if (dto.gender !== undefined) student.gender = normalizedGender(dto.gender);
  student.sanchalanSewa =
    dto.sanchalanSewa !== undefined ? dto.sanchalanSewa?.trim() || null : student.sanchalanSewa;
  student.stageSewa = dto.stageSewa !== undefined ? dto.stageSewa?.trim() || null : student.stageSewa;
  student.normalizedName = normalizeStudentName(student.name);

  await query(
    `UPDATE students SET name=$2, normalized_name=$3, phone=$4, address=$5, grade=$6, age=$7,
      gender=$8, sanchalan_sewa=$9, stage_sewa=$10, updated_at=NOW() WHERE id=$1`,
    [
      student.id,
      student.name,
      student.normalizedName,
      student.phone,
      student.address,
      student.grade,
      student.age,
      student.gender,
      student.sanchalanSewa,
      student.stageSewa,
    ],
  );

  if (dto.status) {
    await query(`UPDATE attendance_records SET status = $2 WHERE id = $1`, [row.id, dto.status]);
  }
  return { success: true, student: toStudentDto(student) };
}

export async function deleteAttendance(dateKey: string, studentId: string) {
  const session = await ensureSession(dateKey);
  const record = await queryOne(
    `SELECT * FROM attendance_records WHERE session_id = $1 AND student_id = $2`,
    [session.id, studentId],
  );
  if (!record) notFound('Attendance record not found');
  await query(`DELETE FROM attendance_records WHERE id = $1`, [record.id]);
  const remaining = await queryOne<{ count: string }>(
    `SELECT COUNT(*)::text AS count FROM attendance_records WHERE student_id = $1`,
    [studentId],
  );
  if (Number(remaining?.count ?? 0) === 0) {
    await query(`DELETE FROM students WHERE id = $1`, [studentId]);
  }
  return { removed: true };
}
