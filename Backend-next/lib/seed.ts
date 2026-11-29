import { query, queryOne } from './db';
import { env } from './env';
import { getSundayWeekNumber, toDateKey } from './dates';
import { normalizeStudentName } from './models';

const SAMPLE_TOPICS = [
  'Leadership & Teamwork',
  'Environmental Awareness',
  'Career Guidance',
  'Health & Wellness',
];

const INITIAL_STUDENTS = [
  { id: '1', name: 'Aarav Sharma', grade: 'Grade 10', rollNumber: '101', phone: '9876543210', address: 'Mumbai', age: 16 },
  { id: '2', name: 'Priya Patel', grade: 'Grade 10', rollNumber: '102', phone: '9876543211', address: 'Delhi', age: 16 },
  { id: '3', name: 'Rohan Mehta', grade: 'Grade 11', rollNumber: '201', phone: '9876543212', address: 'Pune', age: 17 },
  { id: '4', name: 'Sneha Reddy', grade: 'Grade 11', rollNumber: '202', phone: '9876543213', address: 'Hyderabad', age: 17 },
  { id: '5', name: 'Arjun Singh', grade: 'Grade 12', rollNumber: '301', phone: '9876543214', address: 'Jaipur', age: 18 },
  { id: '6', name: 'Kavya Nair', grade: 'Grade 12', rollNumber: '302', phone: '9876543215', address: 'Kochi', age: 18 },
  { id: '7', name: 'Vikram Joshi', grade: 'Grade 10', rollNumber: '103', phone: '9876543216', address: 'Ahmedabad', age: 16 },
  { id: '8', name: 'Ananya Iyer', grade: 'Grade 11', rollNumber: '203', phone: '9876543217', address: 'Chennai', age: 17 },
];

/** Same rule as the Nest seed: fill an empty database, except production unless SEED_ON_EMPTY=true. */
export async function seedIfEmpty() {
  const countRow = await queryOne<{ count: string }>(`SELECT COUNT(*)::text AS count FROM students`);
  const studentCount = Number(countRow?.count ?? 0);
  if (studentCount > 0) {
    console.log(`Database has ${studentCount} students — skipping sample seed.`);
    return;
  }
  const nodeEnv = env('NODE_ENV', 'development');
  if (nodeEnv === 'production' && env('SEED_ON_EMPTY') !== 'true') {
    console.warn(
      'Empty database in production — sample seed skipped. Set SEED_ON_EMPTY=true to seed, or migrate data.',
    );
    return;
  }
  console.log('Empty database detected. Seeding sample data...');
  await seed();
  console.log('Database seeded successfully.');
}

async function seed() {
  for (const student of INITIAL_STUDENTS) {
    await query(
      `INSERT INTO students
        (id, name, normalized_name, grade, roll_number, phone, address, age, created_at, updated_at)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,NOW(),NOW())`,
      [
        student.id,
        student.name,
        normalizeStudentName(student.name),
        student.grade,
        student.rollNumber,
        student.phone,
        student.address,
        student.age,
      ],
    );
  }

  const now = new Date();
  const currentYear = now.getFullYear();
  const statuses = ['present', 'absent', 'late', 'excused'];
  for (let year = currentYear - 1; year <= currentYear; year++) {
    const monthLimit = year === currentYear ? now.getMonth() + 1 : 12;
    for (let month = 1; month <= monthLimit; month++) {
      await buildMonth(year, month, statuses);
    }
  }
}

async function buildMonth(year: number, month: number, statuses: string[]) {
  let date = new Date(year, month - 1, 1);
  let weekNumber = 1;
  while (date.getMonth() === month - 1 && weekNumber <= 4) {
    const daysUntilSunday = (7 - date.getDay()) % 7;
    const sundayDate = new Date(date);
    sundayDate.setDate(date.getDate() + daysUntilSunday);
    if (sundayDate.getMonth() !== month - 1) {
      date.setDate(date.getDate() + 1);
      continue;
    }
    const sessionDate = toDateKey(sundayDate);
    const sessionId = `sess_${year}_${month}_${weekNumber}`;
    await query(
      `INSERT INTO sessions (id, session_date, week_number, topic, created_at, updated_at)
       VALUES ($1,$2,$3,$4,NOW(),NOW())`,
      [sessionId, sessionDate, getSundayWeekNumber(sundayDate), SAMPLE_TOPICS[weekNumber % SAMPLE_TOPICS.length]],
    );
    for (let i = 0; i < INITIAL_STUDENTS.length; i++) {
      const status = statuses[i % 4 === 0 ? 1 : i % 3];
      await query(
        `INSERT INTO attendance_records (id, session_id, student_id, status, notes) VALUES ($1,$2,$3,$4,$5)`,
        [
          `att_${sessionId}_${INITIAL_STUDENTS[i].id}`,
          sessionId,
          INITIAL_STUDENTS[i].id,
          status,
          status === 'absent' ? 'Not informed' : null,
        ],
      );
    }
    const activityDefs = [
      { title: 'Morning Assembly', description: 'Prayer, announcements, and flag hoisting', category: 'Assembly', durationMinutes: 30 },
      { title: 'Group Discussion', description: 'Topic-based student discussion in groups', category: 'Academic', durationMinutes: 45 },
      { title: 'Sports Activity', description: 'Outdoor games and physical fitness', category: 'Sports', durationMinutes: 60 },
    ];
    if (weekNumber % 2 === 0) {
      activityDefs.push({
        title: 'Cultural Program',
        description: 'Music, dance, and drama performances',
        category: 'Cultural',
        durationMinutes: 90,
      });
    }
    for (let a = 0; a < activityDefs.length; a++) {
      const activity = activityDefs[a];
      await query(
        `INSERT INTO activities (id, session_id, title, description, category, duration_minutes)
         VALUES ($1,$2,$3,$4,$5,$6)`,
        [`act_${sessionId}_${a + 1}`, sessionId, activity.title, activity.description, activity.category, activity.durationMinutes],
      );
    }
    weekNumber++;
    date = new Date(sundayDate);
    date.setDate(date.getDate() + 7);
  }
}
