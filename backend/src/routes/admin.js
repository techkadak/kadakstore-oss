import { Router } from 'express';
import { z } from 'zod';

const submitRepoSchema = z.object({
  fullName: z.string().regex(/^[a-zA-Z0-9._-]+\/[a-zA-Z0-9._-]+$/),
  category: z.string().min(2).max(40).optional(),
  featured: z.boolean().optional(),
  hiddenGem: z.boolean().optional(),
  devPick: z.boolean().optional(),
});

const patchAppSchema = z.object({
  category: z.string().min(2).max(40).optional(),
  isFeatured: z.boolean().optional(),
  isHiddenGem: z.boolean().optional(),
  isDevPick: z.boolean().optional(),
  status: z.enum(['active', 'archived', 'blocked']).optional(),
  packageName: z.string().max(120).optional(),
});

const categorySchema = z.object({
  slug: z.string().min(2).max(40).regex(/^[a-z0-9-]+$/),
  name: z.string().min(2).max(40),
  iconKey: z.string().min(2).max(40).optional(),
  description: z.string().max(200).optional(),
  sortOrder: z.number().int().min(1).max(999).optional(),
});

export function createAdminRouter({ db, discoveryService, authMiddleware }) {
  const router = Router();

  router.get('/overview', authMiddleware.requireAdmin, async (_req, res, next) => {
    try {
      const overview = await db.getAdminOverview();
      res.json({ ...overview, githubRateLimit: discoveryService.lastRateLimit });
    } catch (err) {
      next(err);
    }
  });

  router.post('/sync', authMiddleware.requireAdminOrSyncSecret, async (req, res, next) => {
    try {
      const triggerType = req.syncAuthorized ? 'github_action' : 'manual';
      const maxDailyDiscoveries = Math.min(Math.max(Number(req.body?.maxDailyDiscoveries || 15), 1), 30);
      const result = await discoveryService.runDiscoverySync({ triggerType, maxDailyDiscoveries });
      res.json(result);
    } catch (err) {
      next(err);
    }
  });

  router.post('/apps', authMiddleware.requireAdmin, async (req, res, next) => {
    try {
      const payload = submitRepoSchema.parse(req.body);
      const saved = await discoveryService.syncSingleRepo(payload.fullName, {
        category: payload.category,
        featured: payload.featured,
        hiddenGem: payload.hiddenGem,
        devPick: payload.devPick,
        bucket: 'curated',
      });
      if (!saved) {
        return res.status(404).json({ error: 'Repository not found or archived on GitHub' });
      }
      res.status(201).json({ app: saved });
    } catch (err) {
      next(err);
    }
  });

  router.patch('/apps/:id', authMiddleware.requireAdmin, async (req, res, next) => {
    try {
      const patch = patchAppSchema.parse(req.body);
      const updated = await db.updateAppFlags(req.params.id, patch);
      if (!updated) return res.status(404).json({ error: 'App not found' });
      res.json({ app: updated });
    } catch (err) {
      next(err);
    }
  });

  router.delete('/apps/:id', authMiddleware.requireAdmin, async (req, res, next) => {
    try {
      const deleted = await db.deleteApp(req.params.id);
      if (!deleted) return res.status(404).json({ error: 'App not found' });
      res.json({ ok: true });
    } catch (err) {
      next(err);
    }
  });

  router.post('/categories', authMiddleware.requireAdmin, async (req, res, next) => {
    try {
      const payload = categorySchema.parse(req.body);
      const category = await db.upsertCategory(payload);
      res.status(201).json({ category });
    } catch (err) {
      next(err);
    }
  });

  router.delete('/categories/:slug', authMiddleware.requireAdmin, async (req, res, next) => {
    try {
      const deleted = await db.deleteCategory(req.params.slug);
      if (!deleted) return res.status(404).json({ error: 'Category not found' });
      res.json({ ok: true });
    } catch (err) {
      next(err);
    }
  });

  return router;
}
