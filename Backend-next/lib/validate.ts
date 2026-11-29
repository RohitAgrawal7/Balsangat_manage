import { badRequest } from './errors';

const STATUSES = ['present', 'absent', 'late', 'excused'];

function optionalString(body: Record<string, unknown>, key: string, errors: string[]) {
  if (!(key in body)) return undefined;
  if (body[key] === null) return null;
  if (typeof body[key] !== 'string') {
    errors.push(`${key} must be a string`);
    return undefined;
  }
  return body[key] as string;
}

function requiredString(body: Record<string, unknown>, key: string, errors: string[]) {
  if (typeof body[key] !== 'string') {
    errors.push(`${key} must be a string`);
    return '';
  }
  return body[key] as string;
}

function optionalInt(
  body: Record<string, unknown>,
  key: string,
  errors: string[],
  min?: number,
  max?: number,
) {
  if (!(key in body)) return undefined;
  if (body[key] === null) return null;
  if (body[key] === '') return undefined;
  const raw = body[key];
  const n = typeof raw === 'number' ? raw : typeof raw === 'string' && /^-?\d+$/.test(raw) ? Number(raw) : NaN;
  if (!Number.isInteger(n)) {
    errors.push(`${key} must be an integer number`);
    return undefined;
  }
  if (min != null && n < min) errors.push(`${key} must not be less than ${min}`);
  if (max != null && n > max) errors.push(`${key} must not be greater than ${max}`);
  return n;
}

function optionalStatus(body: Record<string, unknown>, errors: string[]) {
  if (!('status' in body) || body.status == null) return undefined;
  if (typeof body.status !== 'string' || !STATUSES.includes(body.status)) {
    errors.push(`status must be one of the following values: ${STATUSES.join(', ')}`);
    return undefined;
  }
  return body.status;
}

function fail(errors: string[]): void {
  if (errors.length) badRequest(errors);
}

export function parseLogin(body: Record<string, unknown>) {
  const errors: string[] = [];
  const username = requiredString(body, 'username', errors);
  const password = requiredString(body, 'password', errors);
  if (typeof body.username === 'string' && username.length < 1) {
    errors.push('username must be longer than or equal to 1 characters');
  }
  if (typeof body.password === 'string' && password.length < 1) {
    errors.push('password must be longer than or equal to 1 characters');
  }
  fail(errors);
  return { username, password };
}

export function parseAttendance(body: Record<string, unknown>) {
  const errors: string[] = [];
  const name = requiredString(body, 'name', errors);
  const date = requiredString(body, 'date', errors);
  const dto = {
    studentId: optionalString(body, 'studentId', errors),
    name,
    phone: optionalString(body, 'phone', errors),
    address: optionalString(body, 'address', errors),
    age: optionalInt(body, 'age', errors, 1, 100),
    grade: optionalString(body, 'grade', errors),
    gender: optionalString(body, 'gender', errors),
    sanchalanSewa: optionalString(body, 'sanchalanSewa', errors),
    stageSewa: optionalString(body, 'stageSewa', errors),
    status: optionalStatus(body, errors),
    topic: optionalString(body, 'topic', errors),
    date,
  };
  fail(errors);
  return dto;
}

export function parsePatchAttendance(body: Record<string, unknown>) {
  const errors: string[] = [];
  const dto = {
    name: optionalString(body, 'name', errors),
    phone: optionalString(body, 'phone', errors),
    address: optionalString(body, 'address', errors),
    grade: optionalString(body, 'grade', errors),
    age: optionalInt(body, 'age', errors, 1, 100),
    gender: optionalString(body, 'gender', errors),
    sanchalanSewa: optionalString(body, 'sanchalanSewa', errors),
    stageSewa: optionalString(body, 'stageSewa', errors),
    status: optionalStatus(body, errors),
  };
  fail(errors);
  return dto;
}

export function parseTopic(body: Record<string, unknown>) {
  const errors: string[] = [];
  const topic = requiredString(body, 'topic', errors);
  fail(errors);
  return topic;
}

export function parseActivity(body: Record<string, unknown>) {
  const errors: string[] = [];
  const dto = {
    id: optionalString(body, 'id', errors),
    title: requiredString(body, 'title', errors),
    description: requiredString(body, 'description', errors),
    category: requiredString(body, 'category', errors),
    durationMinutes: optionalInt(body, 'durationMinutes', errors, 1),
  };
  fail(errors);
  return dto;
}

export function parseStudentUpdate(body: Record<string, unknown>) {
  const errors: string[] = [];
  const dto = {
    name: optionalString(body, 'name', errors),
    phone: optionalString(body, 'phone', errors),
    address: optionalString(body, 'address', errors),
    grade: optionalString(body, 'grade', errors),
    age: optionalInt(body, 'age', errors, 1, 100),
    rollNumber: optionalString(body, 'rollNumber', errors),
    gender: optionalString(body, 'gender', errors),
    sanchalanSewa: optionalString(body, 'sanchalanSewa', errors),
    stageSewa: optionalString(body, 'stageSewa', errors),
  };
  fail(errors);
  return dto;
}
