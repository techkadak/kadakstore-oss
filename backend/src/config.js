import dotenv from 'dotenv';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

dotenv.config();

const __dirname = path.dirname(fileURLToPath(import.meta.url));
export const REPO_ROOT = path.resolve(__dirname, '../..');

function parseList(value) {
  return (value || '')
    .split(',')
    .map((item) => item.trim().toLowerCase())
    .filter(Boolean);
}

export function loadConfig(overrides = {}) {
  return {
    port: Number(overrides.port ?? process.env.PORT ?? 4000),
    nodeEnv: overrides.nodeEnv ?? process.env.NODE_ENV ?? 'development',
    databaseUrl: overrides.databaseUrl ?? process.env.DATABASE_URL ?? '',
    databaseSsl: (overrides.databaseSsl ?? process.env.DATABASE_SSL) === 'true',
    jwtSecret:
      overrides.jwtSecret ??
      process.env.JWT_SECRET ??
      'dev-only-change-me-jwt-secret-32chars-min',
    jwtRefreshSecret:
      overrides.jwtRefreshSecret ??
      process.env.JWT_REFRESH_SECRET ??
      'dev-only-change-me-refresh-secret-32chars',
    tokenEncryptionKey:
      overrides.tokenEncryptionKey ??
      process.env.TOKEN_ENCRYPTION_KEY ??
      '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
    githubToken: overrides.githubToken ?? process.env.GITHUB_TOKEN ?? '',
    githubOAuthClientId:
      overrides.githubOAuthClientId ?? process.env.GITHUB_OAUTH_CLIENT_ID ?? '',
    githubOAuthClientSecret:
      overrides.githubOAuthClientSecret ??
      process.env.GITHUB_OAUTH_CLIENT_SECRET ??
      '',
    githubOAuthCallbackUrl:
      overrides.githubOAuthCallbackUrl ??
      process.env.GITHUB_OAUTH_CALLBACK_URL ??
      'http://localhost:4000/api/auth/github/callback',
    mobileOAuthRedirectUri:
      overrides.mobileOAuthRedirectUri ??
      process.env.MOBILE_OAUTH_REDIRECT_URI ??
      'kadakstore://auth/callback',
    adminEmails: parseList(overrides.adminEmails ?? process.env.ADMIN_EMAILS),
    adminGithubUsernames: parseList(
      overrides.adminGithubUsernames ?? process.env.ADMIN_GITHUB_USERNAMES ?? 'techkadak',
    ),
    syncSecret: overrides.syncSecret ?? process.env.SYNC_SECRET ?? '',
    dailySyncCron: overrides.dailySyncCron ?? process.env.DAILY_SYNC_CRON ?? '0 3 * * *',
    corsOrigin: overrides.corsOrigin ?? process.env.CORS_ORIGIN ?? '*',
  };
}
