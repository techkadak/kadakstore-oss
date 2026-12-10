import pg from 'pg';

const { Pool } = pg;

export function createPool(config) {
  if (!config.databaseUrl) {
    throw new Error('DATABASE_URL is required to connect to PostgreSQL');
  }
  return new Pool({
    connectionString: config.databaseUrl,
    ssl: config.databaseSsl ? { rejectUnauthorized: false } : undefined,
    max: 10,
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 10_000,
  });
}
