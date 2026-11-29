import { query, queryOne } from './db';
import { notFound } from './errors';
import {
  findExistingStudent,
  mapStudent,
  normalizeStudentName,
  normalizedGender,
  toStudentDto,
  type Student,
} from './models';

const STUDENT_SQL = `SELECT id, name, normalized_name, grade, roll_number, phone, address, age, gender, sanchalan_sewa, stage_sewa FROM students`;

export async function listStudents() {
  const rows = await query(`${STUDENT_SQL} ORDER BY name ASC`);
  return rows.map(mapStudent);
}

export async function findAllStudents(search?: string) {
  const students = await listStudents();
  if (!search?.trim()) return students.map(toStudentDto);
  const q = search.trim().toLowerCase();
  return students
    .filter(
      (s) =>
        s.name.toLowerCase().includes(q) ||
        s.phone?.includes(q) ||
        s.grade?.toLowerCase().includes(q),
    )
    .map(toStudentDto);
}

export async function lookupStudent(name: string, phone?: string, studentId?: string) {
  const all = (await query(STUDENT_SQL)).map(mapStudent);
  const found = findExistingStudent(all, { name, phone, studentId });
  return found ? toStudentDto(found) : null;
}

async function saveStudent(student: Student) {
  const row = await queryOne(
    `UPDATE students SET
      name = $2, normalized_name = $3, grade = $4, roll_number = $5, phone = $6,
      address = $7, age = $8, gender = $9, sanchalan_sewa = $10, stage_sewa = $11, updated_at = NOW()
     WHERE id = $1
     RETURNING id, name, normalized_name, grade, roll_number, phone, address, age, gender, sanchalan_sewa, stage_sewa`,
    [
      student.id,
      student.name,
      student.normalizedName,
      student.grade,
      student.rollNumber,
      student.phone,
      student.address,
      student.age,
      student.gender,
      student.sanchalanSewa,
      student.stageSewa,
    ],
  );
  return mapStudent(row!);
}

export async function upsertFromAttendance(input: {
  studentId?: string | null;
  name: string;
  phone?: string | null;
  address?: string | null;
  age?: number | null;
  grade?: string | null;
  gender?: string | null;
  sanchalanSewa?: string | null;
  stageSewa?: string | null;
  idGenerator: () => string;
}): Promise<Student> {
  const all = (await query(STUDENT_SQL)).map(mapStudent);
  const existing = findExistingStudent(all, {
    name: input.name,
    phone: input.phone,
    studentId: input.studentId,
  });
  const gender = input.gender !== undefined ? normalizedGender(input.gender) : undefined;

  if (existing) {
    existing.name = input.name.trim();
    existing.normalizedName = normalizeStudentName(input.name);
    if (input.phone !== undefined) existing.phone = input.phone?.trim() || null;
    if (input.address !== undefined) existing.address = input.address?.trim() || null;
    if (input.grade !== undefined) existing.grade = input.grade?.trim() || null;
    if (input.age !== undefined) existing.age = input.age ?? null;
    if (gender !== undefined) existing.gender = gender;
    if (input.sanchalanSewa !== undefined) existing.sanchalanSewa = input.sanchalanSewa?.trim() || null;
    if (input.stageSewa !== undefined) existing.stageSewa = input.stageSewa?.trim() || null;
    return saveStudent(existing);
  }

  const created = await queryOne(
    `INSERT INTO students
      (id, name, normalized_name, phone, address, grade, age, gender, sanchalan_sewa, stage_sewa, created_at, updated_at)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,NOW(),NOW())
     RETURNING id, name, normalized_name, grade, roll_number, phone, address, age, gender, sanchalan_sewa, stage_sewa`,
    [
      input.idGenerator(),
      input.name.trim(),
      normalizeStudentName(input.name),
      input.phone?.trim() || null,
      input.address?.trim() || null,
      input.grade?.trim() || null,
      input.age ?? null,
      normalizedGender(input.gender),
      input.sanchalanSewa?.trim() || null,
      input.stageSewa?.trim() || null,
    ],
  );
  return mapStudent(created!);
}

export async function updateStudent(
  id: string,
  dto: {
    name?: string | null;
    phone?: string | null;
    address?: string | null;
    grade?: string | null;
    age?: number | null;
    rollNumber?: string | null;
    gender?: string | null;
    sanchalanSewa?: string | null;
    stageSewa?: string | null;
  },
) {
  const row = await queryOne(`${STUDENT_SQL} WHERE id = $1`, [id]);
  if (!row) notFound('Student not found');
  const student = mapStudent(row);
  if (dto.name?.trim()) {
    student.name = dto.name.trim();
    student.normalizedName = normalizeStudentName(dto.name);
  }
  if (dto.phone !== undefined) student.phone = dto.phone?.trim() || null;
  if (dto.address !== undefined) student.address = dto.address?.trim() || null;
  if (dto.grade !== undefined) student.grade = dto.grade?.trim() || null;
  if (dto.age !== undefined) student.age = dto.age ?? null;
  if (dto.rollNumber !== undefined) student.rollNumber = dto.rollNumber?.trim() || null;
  if (dto.gender !== undefined) student.gender = normalizedGender(dto.gender);
  if (dto.sanchalanSewa !== undefined) student.sanchalanSewa = dto.sanchalanSewa?.trim() || null;
  if (dto.stageSewa !== undefined) student.stageSewa = dto.stageSewa?.trim() || null;
  return toStudentDto(await saveStudent(student));
}

export async function removeStudent(id: string) {
  const row = await queryOne(`${STUDENT_SQL} WHERE id = $1`, [id]);
  if (!row) notFound('Student not found');
  const countRow = await queryOne<{ count: string }>(
    `SELECT COUNT(*)::text AS count FROM attendance_records WHERE student_id = $1`,
    [id],
  );
  await query(`DELETE FROM attendance_records WHERE student_id = $1`, [id]);
  await query(`DELETE FROM students WHERE id = $1`, [id]);
  return {
    deleted: true,
    studentId: id,
    attendanceRecordsRemoved: Number(countRow?.count ?? 0),
  };
}
