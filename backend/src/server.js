import { createApp } from './app.js';
import { loadConfig } from './config.js';
import { runMigrations } from './db/migrate.js';
import { createPool } from './db/pool.js';
import { PgRepository } from './db/repository.js';
import { startDailyScheduler } from './services/scheduler.js';

async function main() {
  const config = loadConfig();
  const pool = createPool(config);
  await runMigrations(pool);
  const db = new PgRepository(pool);

  const { app, discoveryService } = createApp({ db, config });
  startDailyScheduler({ config, discoveryService });

  const server = app.listen(config.port, () => {
    console.log(`KadakStore OSS Backend listening on http://0.0.0.0:${config.port}`);
  });

  const shutdown = async () => {
    server.close();
    await pool.end();
    process.exit(0);
  };
  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
}

main().catch((err) => {
  console.error('Failed to start server:', err);
  process.exit(1);
});
