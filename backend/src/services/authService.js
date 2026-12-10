import crypto from 'node:crypto';
import jwt from 'jsonwebtoken';
import { encryptSecret, hashPassword, randomId, verifyPassword } from '../utils/crypto.js';

export class AuthService {
  constructor(db, config, fetchImpl = fetch) {
    this.db = db;
    this.config = config;
    this.fetch = fetchImpl;
  }

  _isAdminEmail(email) {
    return Boolean(email && this.config.adminEmails.includes(email.toLowerCase()));
  }

  _isAdminGithub(username) {
    return Boolean(username && this.config.adminGithubUsernames.includes(username.toLowerCase()));
  }

  async issueTokens(user) {
    const accessToken = jwt.sign(
      { sub: user.id, role: user.role, username: user.username },
      this.config.jwtSecret,
      { expiresIn: '1h' },
    );
    const refreshToken = crypto.randomBytes(40).toString('hex');
    const expiresAt = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000);
    await this.db.storeRefreshToken(user.id, refreshToken, expiresAt);
    return { accessToken, refreshToken, user };
  }

  async register({ email, password, username, displayName }) {
    const existing = await this.db.findUserByEmail(email);
    if (existing) {
      const err = new Error('An account with this email already exists');
      err.statusCode = 409;
      throw err;
    }
    const passwordHash = await hashPassword(password);
    const role = this._isAdminEmail(email) ? 'admin' : 'user';
    const user = await this.db.createUser({
      email: email.toLowerCase().trim(),
      passwordHash,
      username: username.trim(),
      displayName: (displayName || username).trim(),
      role,
    });
    return this.issueTokens(user);
  }

  async login({ email, password }) {
    const row = await this.db.findUserByEmail(email);
    if (!row || !row.password_hash) {
      const err = new Error('Invalid email or password');
      err.statusCode = 401;
      throw err;
    }
    const valid = await verifyPassword(password, row.password_hash);
    if (!valid) {
      const err = new Error('Invalid email or password');
      err.statusCode = 401;
      throw err;
    }
    const user = await this.db.findUserById(row.id);
    return this.issueTokens(user);
  }

  async refresh(refreshToken) {
    const userId = await this.db.consumeRefreshToken(refreshToken);
    if (!userId) {
      const err = new Error('Invalid or expired refresh token');
      err.statusCode = 401;
      throw err;
    }
    const user = await this.db.findUserById(userId);
    if (!user) {
      const err = new Error('User not found');
      err.statusCode = 404;
      throw err;
    }
    return this.issueTokens(user);
  }

  async logout(refreshToken) {
    if (refreshToken) {
      await this.db.revokeRefreshToken(refreshToken);
    }
  }

  buildGithubAuthorizeUrl(redirectUriOverride) {
    if (!this.config.githubOAuthClientId) {
      const err = new Error('GitHub OAuth is not configured on this server');
      err.statusCode = 503;
      throw err;
    }
    const state = jwt.sign(
      { nonce: randomId('st'), redirect: redirectUriOverride || this.config.mobileOAuthRedirectUri },
      this.config.jwtSecret,
      { expiresIn: '10m' },
    );
    const params = new URLSearchParams({
      client_id: this.config.githubOAuthClientId,
      redirect_uri: this.config.githubOAuthCallbackUrl,
      scope: 'read:user user:email',
      state,
    });
    return `https://github.com/login/oauth/authorize?${params.toString()}`;
  }

  async handleGithubCallback({ code, state }) {
    let statePayload;
    try {
      statePayload = jwt.verify(state, this.config.jwtSecret);
    } catch {
      const err = new Error('Invalid or expired OAuth state');
      err.statusCode = 400;
      throw err;
    }

    const tokenRes = await this.fetch('https://github.com/login/oauth/access_token', {
      method: 'POST',
      headers: { Accept: 'application/json', 'Content-Type': 'application/json' },
      body: JSON.stringify({
        client_id: this.config.githubOAuthClientId,
        client_secret: this.config.githubOAuthClientSecret,
        code,
        redirect_uri: this.config.githubOAuthCallbackUrl,
      }),
    });
    const tokenJson = await tokenRes.json();
    if (!tokenRes.ok || !tokenJson.access_token) {
      const err = new Error(tokenJson.error_description || 'GitHub token exchange failed');
      err.statusCode = 401;
      throw err;
    }

    const ghHeaders = {
      Authorization: `Bearer ${tokenJson.access_token}`,
      Accept: 'application/vnd.github+json',
      'User-Agent': 'KadakStore-OSS/1.0',
    };
    const [profileRes, emailsRes] = await Promise.all([
      this.fetch('https://api.github.com/user', { headers: ghHeaders }),
      this.fetch('https://api.github.com/user/emails', { headers: ghHeaders }),
    ]);

    if (!profileRes.ok) {
      const err = new Error('Failed to load GitHub profile');
      err.statusCode = 502;
      throw err;
    }

    const profile = await profileRes.json();
    let primaryEmail = profile.email || null;
    if (!primaryEmail && emailsRes.ok) {
      const emails = await emailsRes.json();
      const primary = emails.find((e) => e.primary && e.verified) || emails.find((e) => e.verified);
      primaryEmail = primary?.email || null;
    }

    const encryptedToken = encryptSecret(tokenJson.access_token, this.config.tokenEncryptionKey);
    const role = this._isAdminGithub(profile.login) || this._isAdminEmail(primaryEmail) ? 'admin' : 'user';

    const user = await this.db.upsertGithubUser({
      githubId: profile.id,
      githubUsername: profile.login,
      email: primaryEmail,
      displayName: profile.name || profile.login,
      avatarUrl: profile.avatar_url,
      encryptedGithubToken: encryptedToken,
      emailVerified: Boolean(primaryEmail),
      role,
    });

    const exchangeCode = await this.db.createOAuthExchangeCode(
      user.id,
      new Date(Date.now() + 5 * 60 * 1000),
    );

    const target = statePayload.redirect || this.config.mobileOAuthRedirectUri;
    const sep = target.includes('?') ? '&' : '?';
    return {
      redirectUrl: `${target}${sep}code=${encodeURIComponent(exchangeCode)}`,
      exchangeCode,
      user,
    };
  }

  async exchangeGithubCode(exchangeCode) {
    const userId = await this.db.consumeOAuthExchangeCode(exchangeCode);
    if (!userId) {
      const err = new Error('Invalid or expired OAuth exchange code');
      err.statusCode = 401;
      throw err;
    }
    const user = await this.db.findUserById(userId);
    if (!user) {
      const err = new Error('User not found');
      err.statusCode = 404;
      throw err;
    }
    return this.issueTokens(user);
  }
}
