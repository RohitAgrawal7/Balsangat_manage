import { config as loadEnv } from 'dotenv';
import { resolve } from 'path';

let loaded = false;

/** Load ../Backend/.env without overriding variables already set (Railway, shell). */
export function loadProjectEnv() {
  if (loaded) return;
  loaded = true;
  loadEnv({ path: resolve(process.cwd(), '../Backend/.env') });
  loadEnv({ path: resolve(process.cwd(), '.env') });
}

export function env(name: string, fallback = ''): string {
  loadProjectEnv();
  return process.env[name]?.trim() || fallback;
}
