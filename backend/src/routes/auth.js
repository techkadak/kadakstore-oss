import { Router } from 'express';
import { z } from 'zod';

const registerSchema = z.object({
  email: z.string().email(),
  password: z.string().min(8).max(128),
  username: z.string().min(3).max(32).regex(/^[a-zA-Z0-9_-]+$/),
  displayName: z.string().min(2).max(60).optional(),
});

const loginSchema = z.object({
  email: z.string().email(),
  password: z.string().min(1),
});

const refreshSchema = z.object({
  refreshToken: z.string().min(16),
});

const exchangeSchema = z.object({
  code: z.string().min(4),
});

export function createAuthRouter({ authService, db, authMiddleware }) {
  const router = Router();

  router.post('/register', async (req, res, next) => {
    try {
      const payload = registerSchema.parse(req.body);
      const result = await authService.register(payload);
      res.status(201).json(result);
    } catch (err) {
      next(err);
    }
  });

  router.post('/login', async (req, res, next) => {
    try {
      const payload = loginSchema.parse(req.body);
      const result = await authService.login(payload);
      res.json(result);
    } catch (err) {
      next(err);
    }
  });

  router.post('/refresh', async (req, res, next) => {
    try {
      const { refreshToken } = refreshSchema.parse(req.body);
      const result = await authService.refresh(refreshToken);
      res.json(result);
    } catch (err) {
      next(err);
    }
  });

  router.post('/logout', async (req, res, next) => {
    try {
      await authService.logout(req.body?.refreshToken);
      res.json({ ok: true });
    } catch (err) {
      next(err);
    }
  });

  router.get('/me', authMiddleware.requireAuth, async (req, res, next) => {
    try {
      const user = await db.findUserById(req.user.id);
      if (!user) return res.status(404).json({ error: 'User not found' });
      res.json({ user });
    } catch (err) {
      next(err);
    }
  });

  router.get('/github/start', (req, res, next) => {
    try {
      const url = authService.buildGithubAuthorizeUrl(req.query.redirect_uri?.toString());
      if (req.query.mode === 'json') {
        return res.json({ authorizeUrl: url });
      }
      return res.redirect(url);
    } catch (err) {
      next(err);
    }
  });

  router.get('/github/callback', async (req, res, next) => {
    try {
      const code = req.query.code?.toString();
      const state = req.query.state?.toString();
      if (!code || !state) {
        return res.status(400).json({ error: 'Missing OAuth code or state' });
      }
      const result = await authService.handleGithubCallback({ code, state });
      return res.redirect(result.redirectUrl);
    } catch (err) {
      next(err);
    }
  });

  router.post('/github/exchange', async (req, res, next) => {
    try {
      const { code } = exchangeSchema.parse(req.body);
      const result = await authService.exchangeGithubCode(code);
      res.json(result);
    } catch (err) {
      next(err);
    }
  });

  return router;
}
