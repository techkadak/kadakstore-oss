import { loadConfig } from '../config.js';
import { runMigrations } from '../db/migrate.js';
import { createPool } from '../db/pool.js';
import { PgRepository } from '../db/repository.js';
import { GitHubDiscoveryService } from '../services/githubDiscovery.js';

const config = loadConfig();
const pool = createPool(config);

try {
  await runMigrations(pool);
  const db = new PgRepository(pool);
  const service = new GitHubDiscoveryService(db, config);
  const result = await service.runDiscoverySync({ triggerType: 'manual' });
  console.log(JSON.stringify(result, null, 2));
} finally {
  await pool.end();
}
