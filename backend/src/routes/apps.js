import { Router } from 'express';
import { z } from 'zod';

const reviewSchema = z.object({
  rating: z.number().int().min(1).max(5),
  title: z.string().max(120).optional(),
  body: z.string().max(2000).optional(),
  appVersion: z.string().max(40).optional(),
});

export function createAppsRouter({ db, authMiddleware }) {
  const router = Router();

  router.get('/feed', async (_req, res, next) => {
    try {
      const feed = await db.getFeed();
      res.json(feed);
    } catch (err) {
      next(err);
    }
  });

  router.get('/categories', async (_req, res, next) => {
    try {
      const categories = await db.listCategories();
      res.json({ categories });
    } catch (err) {
      next(err);
    }
  });

  router.get('/', async (req, res, next) => {
    try {
      const data = await db.queryApps({
        q: req.query.q?.toString(),
        category: req.query.category?.toString(),
        license: req.query.license?.toString(),
        maxSizeMb: req.query.maxSizeMb ? Number(req.query.maxSizeMb) : undefined,
        minSdk: req.query.minSdk ? Number(req.query.minSdk) : undefined,
        downloadableOnly: req.query.downloadableOnly === 'true',
        sort: req.query.sort?.toString() || 'popular',
        page: req.query.page ? Number(req.query.page) : 1,
        limit: req.query.limit ? Number(req.query.limit) : 24,
      });
      res.json(data);
    } catch (err) {
      next(err);
    }
  });

  router.get('/:id', async (req, res, next) => {
    try {
      const app = await db.getAppDetails(decodeURIComponent(req.params.id));
      if (!app) return res.status(404).json({ error: 'App not found' });
      res.json(app);
    } catch (err) {
      next(err);
    }
  });

  router.get('/:id/reviews', async (req, res, next) => {
    try {
      const app = await db.getAppDetails(decodeURIComponent(req.params.id));
      if (!app) return res.status(404).json({ error: 'App not found' });
      const reviews = await db.listAppReviews(app.id);
      res.json({ reviews, avgRating: app.avgRating, reviewCount: app.reviewCount });
    } catch (err) {
      next(err);
    }
  });

  router.post('/:id/reviews', authMiddleware.requireAuth, async (req, res, next) => {
    try {
      const app = await db.getAppDetails(decodeURIComponent(req.params.id));
      if (!app) return res.status(404).json({ error: 'App not found' });
      const payload = reviewSchema.parse(req.body);
      const review = await db.upsertReview({
        userId: req.user.id,
        appId: app.id,
        ...payload,
      });
      res.status(201).json({ review });
    } catch (err) {
      next(err);
    }
  });

  router.delete('/:id/reviews/:reviewId', authMiddleware.requireAuth, async (req, res, next) => {
    try {
      const deleted = await db.deleteReview(
        req.params.reviewId,
        req.user.id,
        req.user.role === 'admin',
      );
      if (!deleted) return res.status(404).json({ error: 'Review not found' });
      res.json({ ok: true });
    } catch (err) {
      next(err);
    }
  });

  return router;
}
