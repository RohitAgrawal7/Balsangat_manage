export type Gender = 'boy' | 'girl';

export interface Student {
  id: string;
  name: string;
  normalizedName: string;
  grade: string | null;
  rollNumber: string | null;
  phone: string | null;
  address: string | null;
  age: number | null;
  gender: string | null;
  sanchalanSewa: string | null;
  stageSewa: string | null;
}

export interface SessionRow {
  id: string;
  sessionDate: string;
  weekNumber: number;
  topic: string | null;
  deletedAt: Date | null;
}

export interface AttendanceRow {
  id: string;
  sessionId: string;
  studentId: string;
  status: string;
  notes: string | null;
}

export interface ActivityRow {
  id: string;
  sessionId: string;
  title: string;
  description: string;
  category: string;
  durationMinutes: number | null;
}

export interface MonthFileRow {
  id: string;
  year: number;
  month: number;
  originalName: string;
  storedName: string;
  mimeType: string;
  size: number;
  createdAt: Date;
  deletedAt: Date | null;
}

export function num(value: unknown): number | null {
  if (value == null || value === '') return null;
  const n = typeof value === 'number' ? value : Number(value);
  return Number.isFinite(n) ? n : null;
}

export function mapStudent(row: Record<string, unknown>): Student {
  return {
    id: String(row.id),
    name: String(row.name),
    normalizedName: String(row.normalized_name),
    grade: (row.grade as string | null) ?? null,
    rollNumber: (row.roll_number as string | null) ?? null,
    phone: (row.phone as string | null) ?? null,
    address: (row.address as string | null) ?? null,
    age: num(row.age),
    gender: (row.gender as string | null) ?? null,
    sanchalanSewa: (row.sanchalan_sewa as string | null) ?? null,
    stageSewa: (row.stage_sewa as string | null) ?? null,
  };
}

export function mapSession(row: Record<string, unknown>): SessionRow {
  return {
    id: String(row.id),
    sessionDate: String(row.session_date).slice(0, 10),
    weekNumber: num(row.week_number) ?? 0,
    topic: (row.topic as string | null) ?? null,
    deletedAt: row.deleted_at ? new Date(row.deleted_at as string) : null,
  };
}

export function mapAttendance(row: Record<string, unknown>): AttendanceRow {
  return {
    id: String(row.id),
    sessionId: String(row.session_id),
    studentId: String(row.student_id),
    status: String(row.status),
    notes: (row.notes as string | null) ?? null,
  };
}

export function mapActivity(row: Record<string, unknown>): ActivityRow {
  return {
    id: String(row.id),
    sessionId: String(row.session_id),
    title: String(row.title),
    description: String(row.description ?? ''),
    category: String(row.category ?? 'Other'),
    durationMinutes: num(row.duration_minutes),
  };
}

export function mapFile(row: Record<string, unknown>): MonthFileRow {
  return {
    id: String(row.id),
    year: num(row.year) ?? 0,
    month: num(row.month) ?? 0,
    originalName: String(row.original_name),
    storedName: String(row.stored_name),
    mimeType: String(row.mime_type),
    size: num(row.size) ?? 0,
    createdAt: new Date(row.created_at as string),
    deletedAt: row.deleted_at ? new Date(row.deleted_at as string) : null,
  };
}

export function normalizeStudentName(name: string): string {
  return name.trim().toLowerCase().replace(/\s+/g, ' ');
}

export function findExistingStudent(
  students: Student[],
  input: { name: string; phone?: string | null; studentId?: string | null },
): Student | undefined {
  if (input.studentId) return students.find((s) => s.id === input.studentId);
  const nameKey = normalizeStudentName(input.name);
  if (!nameKey) return undefined;
  const byName = students.filter((s) => s.normalizedName === nameKey);
  if (byName.length === 0) return undefined;
  if (byName.length === 1) return byName[0];
  const phone = input.phone?.trim();
  if (phone) {
    const phoneMatch = byName.find((s) => s.phone?.trim() === phone);
    if (phoneMatch) return phoneMatch;
  }
  return byName[0];
}

export function toStudentDto(student: Student) {
  return {
    id: student.id,
    name: student.name,
    grade: student.grade ?? undefined,
    rollNumber: student.rollNumber ?? undefined,
    phone: student.phone ?? undefined,
    address: student.address ?? undefined,
    age: student.age ?? undefined,
    gender: (student.gender === 'boy' || student.gender === 'girl'
      ? student.gender
      : undefined) as Gender | undefined,
    sanchalanSewa: student.sanchalanSewa ?? undefined,
    stageSewa: student.stageSewa ?? undefined,
  };
}

export function normalizedGender(gender: string | null | undefined): string | null {
  return gender === 'boy' || gender === 'girl' ? gender : null;
}
