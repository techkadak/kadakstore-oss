import jwt from 'jsonwebtoken';

export function createAuthMiddleware(config) {
  function extractBearer(req) {
    const header = req.headers.authorization || '';
    if (!header.startsWith('Bearer ')) return null;
    return header.slice(7).trim();
  }

  function optionalAuth(req, _res, next) {
    const token = extractBearer(req);
    if (!token) return next();
    try {
      const payload = jwt.verify(token, config.jwtSecret);
      req.user = { id: payload.sub, role: payload.role || 'user', username: payload.username };
    } catch {
      req.user = null;
    }
    return next();
  }

  function requireAuth(req, res, next) {
    const token = extractBearer(req);
    if (!token) {
      return res.status(401).json({ error: 'Authentication required' });
    }
    try {
      const payload = jwt.verify(token, config.jwtSecret);
      req.user = { id: payload.sub, role: payload.role || 'user', username: payload.username };
      return next();
    } catch {
      return res.status(401).json({ error: 'Invalid or expired access token' });
    }
  }

  function requireAdmin(req, res, next) {
    return requireAuth(req, res, () => {
      if (req.user?.role !== 'admin') {
        return res.status(403).json({ error: 'Admin privileges required' });
      }
      return next();
    });
  }

  function requireAdminOrSyncSecret(req, res, next) {
    const syncHeader = req.headers['x-sync-secret'];
    if (config.syncSecret && syncHeader && syncHeader === config.syncSecret) {
      req.syncAuthorized = true;
      return next();
    }
    return requireAdmin(req, res, next);
  }

  return { optionalAuth, requireAuth, requireAdmin, requireAdminOrSyncSecret };
}
