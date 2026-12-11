import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import 'dotenv/config';

const packageRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

function resolvePath(value, fallback) {
  const target = value && value.trim() ? value.trim() : fallback;
  return path.isAbsolute(target) ? target : path.resolve(packageRoot, target);
}

function readOrCreateJwtSecret(dataDir) {
  const fromEnv = process.env.JWT_SECRET?.trim();
  if (fromEnv) return fromEnv;

  const secretFile = path.join(dataDir, '.jwt-secret');
  try {
    const existing = fs.readFileSync(secretFile, 'utf8').trim();
    if (existing) return existing;
  } catch {
    // First run: fall through and generate one.
  }

  fs.mkdirSync(dataDir, { recursive: true });
  const secret = crypto.randomBytes(48).toString('hex');
  fs.writeFileSync(secretFile, secret, { encoding: 'utf8', mode: 0o600 });
  return secret;
}

const nodeEnv = process.env.NODE_ENV || 'development';
const dataDir = resolvePath(process.env.DATA_DIR, './data');
const uploadsDir = path.join(dataDir, 'uploads');
const maxUploadMb = Number(process.env.MAX_UPLOAD_MB || 10);
const corsOrigin = process.env.CORS_ORIGIN?.trim() || '*';

export const config = {
  nodeEnv,
  isProduction: nodeEnv === 'production',
  packageRoot,
  host: process.env.HOST?.trim() || '0.0.0.0',
  port: Number(process.env.PORT || 4000),
  dataDir,
  uploadsDir,
  dbFile: path.join(dataDir, 'muallim.json'),
  jwtSecret: readOrCreateJwtSecret(dataDir),
  jwtExpiresIn: process.env.JWT_EXPIRES_IN?.trim() || '30d',
  corsOrigin: corsOrigin === '*' ? '*' : corsOrigin.split(',').map((value) => value.trim()).filter(Boolean),
  maxUploadBytes: Number.isFinite(maxUploadMb) && maxUploadMb > 0 ? maxUploadMb * 1024 * 1024 : 10 * 1024 * 1024,
  logFormat: process.env.LOG_FORMAT?.trim() || (nodeEnv === 'test' ? 'off' : 'dev'),
};
