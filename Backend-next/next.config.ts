import { config as loadEnv } from 'dotenv';
import { resolve } from 'path';
import type { NextConfig } from 'next';

// Reuse the existing Nest backend env locally. Real env vars (Railway) win.
loadEnv({ path: resolve(process.cwd(), '../Backend/.env') });
loadEnv({ path: resolve(process.cwd(), '.env') });

const nextConfig: NextConfig = {
  poweredByHeader: false,
  serverExternalPackages: ['pg'],
  // CORS origin is not a secret. Route handlers read the rest from process.env.
  env: {
    CORS_ORIGIN: process.env.CORS_ORIGIN ?? 'http://localhost:5173',
  },
};

export default nextConfig;
