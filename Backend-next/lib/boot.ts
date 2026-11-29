import { env } from './env';
import { query } from './db';
import { purgeExpired } from './trash';
import { seedIfEmpty } from './seed';

const globalBoot = globalThis as { __smBoot?: boolean };

export async function boot() {
  if (globalBoot.__smBoot) return;
  await query('SELECT 1');
  await seedIfEmpty();
  await purgeExpired();
  globalBoot.__smBoot = true;
  if (process.env.VERCEL) return;
  const keepAliveMs = Number(env('DB_KEEPALIVE_MS', String(4 * 60 * 1000)));
  const timer = setInterval(() => {
    void query('SELECT 1').catch(() => undefined);
  }, keepAliveMs);
  const purgeTimer = setInterval(() => {
    void purgeExpired().catch((error) => console.error(error));
  }, 60 * 60 * 1000);
  timer.unref?.();
  purgeTimer.unref?.();
  console.log(
    `Student Management API (${env('NODE_ENV', 'development')}) on port ${env('PORT', '3000')}`,
  );
}
