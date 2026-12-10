import { Router } from 'express';

export function createHealthRouter({ db, discoveryService }) {
  const router = Router();
  router.get('/', async (_req, res, next) => {
    try {
      await db.ping();
      const overview = await db.getAdminOverview();
      res.json({
        status: 'ok',
        service: 'kadakstore-oss-backend',
        stats: overview.stats,
        lastSync: overview.recentSyncRuns[0] || null,
        githubRateLimit: discoveryService.lastRateLimit,
      });
    } catch (err) {
      next(err);
    }
  });
  return router;
}
