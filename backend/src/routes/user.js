import { Router } from 'express';
import { z } from 'zod';

const collectionSchema = z.object({
  name: z.string().min(2).max(60),
  description: z.string().max(240).optional(),
  isPublic: z.boolean().optional(),
});

const downloadLogSchema = z.object({
  appId: z.string().min(1),
  version: z.string().min(1).max(60),
  sha256Verified: z.boolean().optional(),
});

const preferencesSchema = z.object({
  theme: z.record(z.any()).optional(),
  settings: z.record(z.any()).optional(),
  // Client ka theme-change time (epoch ms). Bina iske server receipt
  // time hi "updatedAt" banta tha aur dheere land hua purana sync
  // naya lagkar dusre device ki nayi pasand kuchal deta tha.
  updatedAtMs: z.number().int().nonnegative().optional(),
});

export function createUserRouter({ db, authMiddleware }) {
  const router = Router();
  router.use(authMiddleware.requireAuth);

  router.get('/favorites', async (req, res, next) => {
    try {
      const favorites = await db.listFavorites(req.user.id);
      res.json({ favorites });
    } catch (err) {
      next(err);
    }
  });

  router.post('/favorites/:appId', async (req, res, next) => {
    try {
      await db.addFavorite(req.user.id, req.params.appId);
      res.status(201).json({ ok: true });
    } catch (err) {
      next(err);
    }
  });

  router.delete('/favorites/:appId', async (req, res, next) => {
    try {
      await db.removeFavorite(req.user.id, req.params.appId);
      res.json({ ok: true });
    } catch (err) {
      next(err);
    }
  });

  router.get('/collections', async (req, res, next) => {
    try {
      const collections = await db.listCollections(req.user.id);
      res.json({ collections });
    } catch (err) {
      next(err);
    }
  });

  router.post('/collections', async (req, res, next) => {
    try {
      const payload = collectionSchema.parse(req.body);
      const collection = await db.createCollection(req.user.id, payload);
      res.status(201).json({ collection });
    } catch (err) {
      next(err);
    }
  });

  router.post('/collections/:id/items', async (req, res, next) => {
    try {
      const appId = z.string().min(1).parse(req.body?.appId);
      const ok = await db.addToCollection(req.user.id, req.params.id, appId);
      if (!ok) return res.status(404).json({ error: 'Collection not found' });
      res.status(201).json({ ok: true });
    } catch (err) {
      next(err);
    }
  });

  router.delete('/collections/:id/items/:appId', async (req, res, next) => {
    try {
      const ok = await db.removeFromCollection(req.user.id, req.params.id, req.params.appId);
      if (!ok) return res.status(404).json({ error: 'Collection not found' });
      res.json({ ok: true });
    } catch (err) {
      next(err);
    }
  });

  router.delete('/collections/:id', async (req, res, next) => {
    try {
      const ok = await db.deleteCollection(req.user.id, req.params.id);
      if (!ok) return res.status(404).json({ error: 'Collection not found' });
      res.json({ ok: true });
    } catch (err) {
      next(err);
    }
  });

  router.get('/downloads', async (req, res, next) => {
    try {
      const history = await db.listDownloadHistory(req.user.id);
      res.json({ history });
    } catch (err) {
      next(err);
    }
  });

  router.post('/downloads', async (req, res, next) => {
    try {
      const payload = downloadLogSchema.parse(req.body);
      await db.recordDownload(req.user.id, payload);
      res.status(201).json({ ok: true });
    } catch (err) {
      next(err);
    }
  });

  router.get('/preferences', async (req, res, next) => {
    try {
      const prefs = await db.getPreferences(req.user.id);
      res.json(prefs);
    } catch (err) {
      next(err);
    }
  });

  router.put('/preferences', async (req, res, next) => {
    try {
      const payload = preferencesSchema.parse(req.body);
      const saved = await db.savePreferences(req.user.id, payload);
      res.json(saved);
    } catch (err) {
      next(err);
    }
  });

  return router;
}
