import cron from 'node-cron';

export function startDailyScheduler({ config, discoveryService }) {
  if (!cron.validate(config.dailySyncCron)) {
    console.warn(`[Scheduler] Invalid DAILY_SYNC_CRON "${config.dailySyncCron}", skipping cron.`);
    return null;
  }
  const task = cron.schedule(config.dailySyncCron, async () => {
    try {
      console.log('[Scheduler] Running daily GitHub discovery sync...');
      const res = await discoveryService.runDiscoverySync({ triggerType: 'cron' });
      console.log(`[Scheduler] Done: discovered=${res.appsDiscovered}, updated=${res.appsUpdated}`);
    } catch (err) {
      console.error('[Scheduler] Sync error:', err.message);
    }
  });
  return task;
}
