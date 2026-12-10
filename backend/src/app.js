import cors from 'cors';
import express from 'express';
import rateLimit from 'express-rate-limit';
import helmet from 'helmet';
import { createAuthMiddleware } from './middleware/auth.js';
import { errorHandler } from './middleware/errorHandler.js';
import { createAdminRouter } from './routes/admin.js';
import { createAppsRouter } from './routes/apps.js';
import { createAuthRouter } from './routes/auth.js';
import { createHealthRouter } from './routes/health.js';
import { createUserRouter } from './routes/user.js';
import { AuthService } from './services/authService.js';
import { GitHubDiscoveryService } from './services/githubDiscovery.js';

export function createApp({ db, config, fetchImpl = fetch, discoveryService = null }) {
  const app = express();
  const authMiddleware = createAuthMiddleware(config);
  const authService = new AuthService(db, config, fetchImpl);
  const discovery = discoveryService || new GitHubDiscoveryService(db, config, fetchImpl);

  app.use(helmet());
  app.use(cors({ origin: config.corsOrigin === '*' ? true : config.corsOrigin.split(',') }));
  app.use(express.json({ limit: '1mb' }));
  app.use(
    rateLimit({
      windowMs: 60 * 1000,
      max: 180,
      standardHeaders: true,
      legacyHeaders: false,
    }),
  );

  app.get('/', (_req, res) => {
    res.json({ name: 'KadakStore OSS Backend', version: '1.0.0', docs: '/api/health' });
  });

  app.use('/api/health', createHealthRouter({ db, discoveryService: discovery }));
  app.use('/api/auth', createAuthRouter({ authService, db, authMiddleware }));
  app.use('/api/apps', createAppsRouter({ db, authMiddleware }));
  app.use('/api/user', createUserRouter({ db, authMiddleware }));
  app.use('/api/admin', createAdminRouter({ db, discoveryService: discovery, authMiddleware }));

  app.use((_req, res) => {
    res.status(404).json({ error: 'Endpoint not found' });
  });

  app.use(errorHandler);
  return { app, discoveryService: discovery, authService };
}
