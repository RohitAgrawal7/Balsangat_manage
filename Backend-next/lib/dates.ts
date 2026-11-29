/** Normalize a calendar date to `YYYY-MM-DD` (local calendar for Date instances). */
export function toDateKey(value: string | Date): string {
  if (typeof value === 'string') {
    const raw = value.trim();
    if (/^\d{4}-\d{2}-\d{2}/.test(raw)) return raw.slice(0, 10);
    const parsed = new Date(raw);
    if (Number.isNaN(parsed.getTime())) {
      throw new Error(`Invalid date value: ${value}`);
    }
    return toDateKey(parsed);
  }
  const y = value.getFullYear();
  const m = String(value.getMonth() + 1).padStart(2, '0');
  const d = String(value.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

export function parseDateKey(value: string | Date): Date {
  const [y, m, d] = toDateKey(value).split('-').map(Number);
  return new Date(y, m - 1, d);
}

export function getSundayWeekNumber(date: Date): number {
  if (date.getDay() !== 0) return date.getDate();
  let count = 0;
  const cursor = new Date(date.getFullYear(), date.getMonth(), 1);
  const target = new Date(date.getFullYear(), date.getMonth(), date.getDate());
  while (cursor <= target) {
    if (cursor.getDay() === 0) count++;
    cursor.setDate(cursor.getDate() + 1);
  }
  return count || date.getDate();
}

export function sessionLabel(date: Date): string {
  if (date.getDay() === 0) return `Sunday ${getSundayWeekNumber(date)}`;
  const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  return `${days[date.getDay()]}, ${date.getDate()}`;
}

export function asDate(value: Date | string): Date {
  return value instanceof Date ? value : new Date(value);
}
