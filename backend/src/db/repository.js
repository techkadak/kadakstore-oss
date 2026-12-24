import { randomId, sha256Hex } from '../utils/crypto.js';

function mapAppRow(row) {
  if (!row) return null;
  return {
    id: row.id,
    githubOwner: row.github_owner,
    githubRepo: row.github_repo,
    fullName: row.full_name,
    packageName: row.package_name,
    name: row.name,
    tagline: row.tagline,
    description: row.description,
    category: row.category_slug,
    developerName: row.developer_name,
    developerUrl: row.developer_url,
    developerAvatarUrl: row.developer_avatar_url,
    iconUrl: row.icon_url,
    screenshots: Array.isArray(row.screenshots) ? row.screenshots : [],
    videoUrl: row.video_url,
    license: row.license_spdx,
    stars: Number(row.stars ?? 0),
    forks: Number(row.forks ?? 0),
    openIssues: Number(row.open_issues ?? 0),
    topics: Array.isArray(row.topics) ? row.topics : [],
    homepageUrl: row.homepage_url,
    repoUrl: row.repo_url,
    latestVersion: row.latest_version,
    latestTag: row.latest_tag,
    releaseDate: row.release_date ? new Date(row.release_date).toISOString() : null,
    repoUpdatedAt: row.repo_updated_at ? new Date(row.repo_updated_at).toISOString() : null,
    apkDownloadUrl: row.apk_download_url,
    apkFileName: row.apk_file_name,
    apkSizeBytes: Number(row.apk_size_bytes ?? 0),
    apkSha256: row.apk_sha256,
    minSdk: row.min_sdk != null ? Number(row.min_sdk) : null,
    targetSdk: row.target_sdk != null ? Number(row.target_sdk) : null,
    permissions: Array.isArray(row.permissions) ? row.permissions : [],
    changelog: row.changelog || '',
    downloadAvailable: Boolean(row.download_available),
    isFeatured: Boolean(row.is_featured),
    isHiddenGem: Boolean(row.is_hidden_gem),
    isDevPick: Boolean(row.is_dev_pick),
    discoveryBucket: row.discovery_bucket,
    discoveredAt: row.discovered_at ? new Date(row.discovered_at).toISOString() : null,
    lastSyncedAt: row.last_synced_at ? new Date(row.last_synced_at).toISOString() : null,
    status: row.status,
    avgRating: row.avg_rating != null ? Number(Number(row.avg_rating).toFixed(2)) : 0,
    reviewCount: Number(row.review_count ?? 0),
  };
}

function mapUserRow(row) {
  if (!row) return null;
  return {
    id: row.id,
    email: row.email,
    username: row.username,
    displayName: row.display_name,
    avatarUrl: row.avatar_url,
    role: row.role,
    githubId: row.github_id,
    githubUsername: row.github_username,
    emailVerified: Boolean(row.email_verified),
    createdAt: row.created_at ? new Date(row.created_at).toISOString() : null,
  };
}

export class PgRepository {
  constructor(pool) {
    this.pool = pool;
  }

  async ping() {
    await this.pool.query('SELECT 1');
    return true;
  }

  async listCategories() {
    const { rows } = await this.pool.query(
      'SELECT slug, name, icon_key, description, sort_order FROM categories ORDER BY sort_order ASC, name ASC',
    );
    return rows.map((r) => ({
      slug: r.slug,
      name: r.name,
      iconKey: r.icon_key,
      description: r.description,
      sortOrder: r.sort_order,
    }));
  }

  async upsertCategory(cat) {
    const { rows } = await this.pool.query(
      `INSERT INTO categories (slug, name, icon_key, description, sort_order)
       VALUES ($1, $2, $3, $4, $5)
       ON CONFLICT (slug) DO UPDATE SET
         name = EXCLUDED.name,
         icon_key = EXCLUDED.icon_key,
         description = EXCLUDED.description,
         sort_order = EXCLUDED.sort_order
       RETURNING slug, name, icon_key, description, sort_order`,
      [cat.slug, cat.name, cat.iconKey || 'widgets', cat.description || '', cat.sortOrder ?? 100],
    );
    return rows[0];
  }

  async deleteCategory(slug) {
    await this.pool.query("UPDATE apps SET category_slug = 'utilities' WHERE category_slug = $1", [slug]);
    const res = await this.pool.query('DELETE FROM categories WHERE slug = $1', [slug]);
    return res.rowCount > 0;
  }

  async findUserByEmail(email) {
    const { rows } = await this.pool.query('SELECT * FROM users WHERE LOWER(email) = LOWER($1) LIMIT 1', [email]);
    return rows[0] || null;
  }

  async findUserByGithubId(githubId) {
    const { rows } = await this.pool.query('SELECT * FROM users WHERE github_id = $1 LIMIT 1', [String(githubId)]);
    return rows[0] || null;
  }

  async findUserById(id) {
    const { rows } = await this.pool.query('SELECT * FROM users WHERE id = $1 LIMIT 1', [id]);
    return rows[0] ? mapUserRow(rows[0]) : null;
  }

  async getUserEncryptedGithubToken(id) {
    const { rows } = await this.pool.query('SELECT encrypted_github_token FROM users WHERE id = $1 LIMIT 1', [id]);
    return rows[0]?.encrypted_github_token || null;
  }

  async createUser(input) {
    const id = input.id || randomId('usr');
    const { rows } = await this.pool.query(
      `INSERT INTO users (id, email, password_hash, username, display_name, avatar_url, role, github_id, github_username, encrypted_github_token, email_verified)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
       RETURNING *`,
      [
        id,
        input.email || null,
        input.passwordHash || null,
        input.username,
        input.displayName,
        input.avatarUrl || null,
        input.role || 'user',
        input.githubId ? String(input.githubId) : null,
        input.githubUsername || null,
        input.encryptedGithubToken || null,
        Boolean(input.emailVerified),
      ],
    );
    return mapUserRow(rows[0]);
  }

  async upsertGithubUser(input) {
    const existing = await this.findUserByGithubId(input.githubId);
    if (existing) {
      const { rows } = await this.pool.query(
        `UPDATE users SET
           display_name = COALESCE($2, display_name),
           avatar_url = COALESCE($3, avatar_url),
           github_username = $4,
           encrypted_github_token = COALESCE($5, encrypted_github_token),
           role = CASE WHEN $6 = 'admin' THEN 'admin' ELSE role END,
           updated_at = NOW()
         WHERE id = $1
         RETURNING *`,
        [
          existing.id,
          input.displayName,
          input.avatarUrl,
          input.githubUsername,
          input.encryptedGithubToken,
          input.role || 'user',
        ],
      );
      return mapUserRow(rows[0]);
    }
    const baseUsername = String(input.githubUsername || 'gh_user').replace(/[^a-zA-Z0-9_-]/g, '_');
    let username = baseUsername;
    const { rows: existingName } = await this.pool.query('SELECT id FROM users WHERE username = $1', [username]);
    if (existingName.length > 0) {
      username = `${baseUsername}_${Math.random().toString(36).slice(2, 6)}`;
    }
    return this.createUser({ ...input, username });
  }

  async storeRefreshToken(userId, rawToken, expiresAt) {
    const id = randomId('rt');
    const tokenHash = sha256Hex(rawToken);
    await this.pool.query(
      'INSERT INTO refresh_tokens (id, user_id, token_hash, expires_at) VALUES ($1, $2, $3, $4)',
      [id, userId, tokenHash, expiresAt],
    );
  }

  async consumeRefreshToken(rawToken) {
    const tokenHash = sha256Hex(rawToken);
    const { rows } = await this.pool.query(
      `UPDATE refresh_tokens SET revoked_at = NOW()
       WHERE token_hash = $1 AND revoked_at IS NULL AND expires_at > NOW()
       RETURNING user_id`,
      [tokenHash],
    );
    return rows[0]?.user_id || null;
  }

  async revokeRefreshToken(rawToken) {
    const tokenHash = sha256Hex(rawToken);
    await this.pool.query('UPDATE refresh_tokens SET revoked_at = NOW() WHERE token_hash = $1', [tokenHash]);
  }

  async createOAuthExchangeCode(userId, expiresAt) {
    const code = randomId('ghx');
    await this.pool.query(
      'INSERT INTO oauth_exchange_codes (code, user_id, expires_at) VALUES ($1, $2, $3)',
      [code, userId, expiresAt],
    );
    return code;
  }

  async consumeOAuthExchangeCode(code) {
    const { rows } = await this.pool.query(
      `UPDATE oauth_exchange_codes SET used_at = NOW()
       WHERE code = $1 AND used_at IS NULL AND expires_at > NOW()
       RETURNING user_id`,
      [code],
    );
    return rows[0]?.user_id || null;
  }

  async upsertAppWithReleases(appData, releases = []) {
    const id = appData.id || appData.fullName.toLowerCase().replace(/[^a-z0-9]+/g, '-');
    const { rows } = await this.pool.query(
      `INSERT INTO apps (
         id, github_owner, github_repo, full_name, package_name, name, tagline, description,
         category_slug, developer_name, developer_url, developer_avatar_url, icon_url,
         screenshots, video_url, license_spdx, stars, forks, open_issues, topics,
         homepage_url, repo_url, latest_version, latest_tag, release_date, repo_updated_at,
         apk_download_url, apk_file_name, apk_size_bytes, apk_sha256, min_sdk, target_sdk,
         permissions, changelog, download_available, is_featured, is_hidden_gem, is_dev_pick,
         discovery_bucket, discovered_at, last_synced_at, status
       ) VALUES (
         $1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14::jsonb,$15,$16,$17,$18,$19,$20,
         $21,$22,$23,$24,$25,$26,$27,$28,$29,$30,$31,$32,$33::jsonb,$34,$35,$36,$37,$38,$39,
         COALESCE($40, NOW()), NOW(), COALESCE($41, 'active')
       )
       ON CONFLICT (full_name) DO UPDATE SET
         package_name = COALESCE(EXCLUDED.package_name, apps.package_name),
         name = EXCLUDED.name,
         tagline = EXCLUDED.tagline,
         description = EXCLUDED.description,
         category_slug = COALESCE(NULLIF(apps.category_slug, 'utilities'), EXCLUDED.category_slug),
         developer_name = EXCLUDED.developer_name,
         developer_url = EXCLUDED.developer_url,
         developer_avatar_url = EXCLUDED.developer_avatar_url,
         icon_url = EXCLUDED.icon_url,
         screenshots = EXCLUDED.screenshots,
         video_url = COALESCE(EXCLUDED.video_url, apps.video_url),
         license_spdx = EXCLUDED.license_spdx,
         stars = EXCLUDED.stars,
         forks = EXCLUDED.forks,
         open_issues = EXCLUDED.open_issues,
         topics = EXCLUDED.topics,
         homepage_url = EXCLUDED.homepage_url,
         repo_url = EXCLUDED.repo_url,
         latest_version = EXCLUDED.latest_version,
         latest_tag = EXCLUDED.latest_tag,
         release_date = EXCLUDED.release_date,
         repo_updated_at = EXCLUDED.repo_updated_at,
         apk_download_url = EXCLUDED.apk_download_url,
         apk_file_name = EXCLUDED.apk_file_name,
         apk_size_bytes = EXCLUDED.apk_size_bytes,
         apk_sha256 = EXCLUDED.apk_sha256,
         min_sdk = COALESCE(EXCLUDED.min_sdk, apps.min_sdk),
         target_sdk = COALESCE(EXCLUDED.target_sdk, apps.target_sdk),
         permissions = CASE WHEN jsonb_array_length(EXCLUDED.permissions) > 0 THEN EXCLUDED.permissions ELSE apps.permissions END,
         changelog = EXCLUDED.changelog,
         download_available = EXCLUDED.download_available,
         is_featured = apps.is_featured OR EXCLUDED.is_featured,
         is_hidden_gem = apps.is_hidden_gem OR EXCLUDED.is_hidden_gem,
         is_dev_pick = apps.is_dev_pick OR EXCLUDED.is_dev_pick,
         discovery_bucket = EXCLUDED.discovery_bucket,
         last_synced_at = NOW()
       RETURNING *`,
      [
        id,
        appData.githubOwner,
        appData.githubRepo,
        appData.fullName,
        appData.packageName || null,
        appData.name,
        appData.tagline || '',
        appData.description || '',
        appData.category || 'utilities',
        appData.developerName,
        appData.developerUrl,
        appData.developerAvatarUrl || null,
        appData.iconUrl || null,
        JSON.stringify(appData.screenshots || []),
        appData.videoUrl || null,
        appData.license || null,
        appData.stars || 0,
        appData.forks || 0,
        appData.openIssues || 0,
        appData.topics || [],
        appData.homepageUrl || null,
        appData.repoUrl,
        appData.latestVersion || null,
        appData.latestTag || null,
        appData.releaseDate || null,
        appData.repoUpdatedAt || null,
        appData.apkDownloadUrl || null,
        appData.apkFileName || null,
        appData.apkSizeBytes || 0,
        appData.apkSha256 || null,
        appData.minSdk ?? null,
        appData.targetSdk ?? null,
        JSON.stringify(appData.permissions || []),
        appData.changelog || '',
        Boolean(appData.downloadAvailable),
        Boolean(appData.isFeatured),
        Boolean(appData.isHiddenGem),
        Boolean(appData.isDevPick),
        appData.discoveryBucket || 'curated',
        appData.discoveredAt || null,
        appData.status || 'active',
      ],
    );

    const saved = rows[0];
    for (const rel of releases) {
      await this.pool.query(
        `INSERT INTO app_releases (id, app_id, tag_name, version_name, release_notes, published_at, assets)
         VALUES ($1, $2, $3, $4, $5, $6, $7::jsonb)
         ON CONFLICT (app_id, tag_name) DO UPDATE SET
           version_name = EXCLUDED.version_name,
           release_notes = EXCLUDED.release_notes,
           published_at = EXCLUDED.published_at,
           assets = EXCLUDED.assets`,
        [
          `${saved.id}_${rel.tagName}`.slice(0, 120),
          saved.id,
          rel.tagName,
          rel.versionName || rel.tagName,
          rel.releaseNotes || '',
          rel.publishedAt || null,
          JSON.stringify(rel.assets || []),
        ],
      );
    }
    return mapAppRow(saved);
  }

  async getFeed() {
    const baseSelect = `
      SELECT a.*,
        COALESCE(r.avg_rating, 0) AS avg_rating,
        COALESCE(r.review_count, 0) AS review_count
      FROM apps a
      LEFT JOIN (
        SELECT app_id, AVG(rating)::float AS avg_rating, COUNT(*)::int AS review_count
        FROM user_reviews GROUP BY app_id
      ) r ON r.app_id = a.id
      WHERE a.status = 'active'
    `;
    const [spotlight, daily, recentRel, recentUpd, trending, popular, hidden, picks, categories] =
      await Promise.all([
        this.pool.query(`${baseSelect} AND a.is_featured = TRUE ORDER BY a.stars DESC LIMIT 8`),
        this.pool.query(`${baseSelect} ORDER BY a.discovered_at DESC, a.stars DESC LIMIT 15`),
        this.pool.query(`${baseSelect} AND a.release_date IS NOT NULL ORDER BY a.release_date DESC LIMIT 15`),
        this.pool.query(`${baseSelect} ORDER BY COALESCE(a.repo_updated_at, a.last_synced_at) DESC LIMIT 15`),
        this.pool.query(`${baseSelect} AND a.download_available = TRUE ORDER BY a.stars DESC, a.release_date DESC NULLS LAST LIMIT 15`),
        this.pool.query(`${baseSelect} ORDER BY a.stars DESC LIMIT 15`),
        this.pool.query(`${baseSelect} AND a.is_hidden_gem = TRUE ORDER BY a.stars DESC LIMIT 12`),
        this.pool.query(`${baseSelect} AND a.is_dev_pick = TRUE ORDER BY a.stars DESC LIMIT 12`),
        this.listCategories(),
      ]);

    return {
      spotlight: spotlight.rows.map(mapAppRow),
      dailyRadar: daily.rows.map(mapAppRow),
      recentlyReleased: recentRel.rows.map(mapAppRow),
      recentlyUpdated: recentUpd.rows.map(mapAppRow),
      trending: trending.rows.map(mapAppRow),
      popular: popular.rows.map(mapAppRow),
      hiddenGems: hidden.rows.map(mapAppRow),
      devPicks: picks.rows.map(mapAppRow),
      categories,
    };
  }

  async queryApps(filters = {}) {
    const conditions = ["a.status = 'active'"];
    const params = [];
    const addParam = (val) => {
      params.push(val);
      return `$${params.length}`;
    };

    if (filters.q) {
      const p = addParam(`%${filters.q.trim()}%`);
      conditions.push(`(a.name ILIKE ${p} OR a.full_name ILIKE ${p} OR a.tagline ILIKE ${p} OR a.description ILIKE ${p} OR a.developer_name ILIKE ${p})`);
    }
    if (filters.category) {
      const p = addParam(filters.category);
      conditions.push(`a.category_slug = ${p}`);
    }
    if (filters.license) {
      const p = addParam(filters.license);
      conditions.push(`LOWER(a.license_spdx) = LOWER(${p})`);
    }
    if (filters.maxSizeMb != null && Number(filters.maxSizeMb) > 0) {
      const p = addParam(Number(filters.maxSizeMb) * 1024 * 1024);
      conditions.push(`a.apk_size_bytes > 0 AND a.apk_size_bytes <= ${p}`);
    }
    if (filters.minSdk != null && Number(filters.minSdk) > 0) {
      const p = addParam(Number(filters.minSdk));
      conditions.push(`(a.min_sdk IS NULL OR a.min_sdk <= ${p})`);
    }
    if (filters.downloadableOnly) {
      conditions.push('a.download_available = TRUE');
    }

    let orderClause = 'a.stars DESC';
    if (filters.sort === 'latest') orderClause = 'a.release_date DESC NULLS LAST, a.stars DESC';
    else if (filters.sort === 'updated') orderClause = 'COALESCE(a.repo_updated_at, a.last_synced_at) DESC';
    else if (filters.sort === 'rating') orderClause = 'avg_rating DESC, review_count DESC, a.stars DESC';

    const limit = Math.min(Math.max(Number(filters.limit || 24), 1), 60);
    const page = Math.max(Number(filters.page || 1), 1);
    const offset = (page - 1) * limit;

    const whereSql = conditions.join(' AND ');
    const countRes = await this.pool.query(`SELECT COUNT(*)::int AS total FROM apps a WHERE ${whereSql}`, params);

    const limitParam = addParam(limit);
    const offsetParam = addParam(offset);
    const { rows } = await this.pool.query(
      `SELECT a.*, COALESCE(r.avg_rating, 0) AS avg_rating, COALESCE(r.review_count, 0) AS review_count
       FROM apps a
       LEFT JOIN (
         SELECT app_id, AVG(rating)::float AS avg_rating, COUNT(*)::int AS review_count
         FROM user_reviews GROUP BY app_id
       ) r ON r.app_id = a.id
       WHERE ${whereSql}
       ORDER BY ${orderClause}
       LIMIT ${limitParam} OFFSET ${offsetParam}`,
      params,
    );

    return {
      items: rows.map(mapAppRow),
      total: countRes.rows[0].total,
      page,
      limit,
    };
  }

  async getAppDetails(idOrFullName) {
    const { rows } = await this.pool.query(
      `SELECT a.*, COALESCE(r.avg_rating, 0) AS avg_rating, COALESCE(r.review_count, 0) AS review_count
       FROM apps a
       LEFT JOIN (
         SELECT app_id, AVG(rating)::float AS avg_rating, COUNT(*)::int AS review_count
         FROM user_reviews GROUP BY app_id
       ) r ON r.app_id = a.id
       WHERE a.id = $1 OR LOWER(a.full_name) = LOWER($1)
       LIMIT 1`,
      [idOrFullName],
    );
    if (rows.length === 0) return null;
    const app = mapAppRow(rows[0]);

    const [releasesRes, similarRes, reviewsRes] = await Promise.all([
      this.pool.query(
        'SELECT tag_name, version_name, release_notes, published_at, assets FROM app_releases WHERE app_id = $1 ORDER BY published_at DESC NULLS LAST LIMIT 15',
        [app.id],
      ),
      this.pool.query(
        `SELECT a.*, 0 AS avg_rating, 0 AS review_count FROM apps a
         WHERE a.status = 'active' AND a.category_slug = $1 AND a.id <> $2
         ORDER BY a.stars DESC LIMIT 6`,
        [app.category, app.id],
      ),
      this.listAppReviews(app.id),
    ]);

    return {
      ...app,
      releases: releasesRes.rows.map((rel) => ({
        tagName: rel.tag_name,
        versionName: rel.version_name,
        releaseNotes: rel.release_notes,
        publishedAt: rel.published_at ? new Date(rel.published_at).toISOString() : null,
        assets: rel.assets || [],
      })),
      similarApps: similarRes.rows.map(mapAppRow),
      reviews: reviewsRes,
    };
  }

  async updateAppFlags(id, patch) {
    const fields = [];
    const params = [id];
    const allowed = {
      category: 'category_slug',
      isFeatured: 'is_featured',
      isHiddenGem: 'is_hidden_gem',
      isDevPick: 'is_dev_pick',
      status: 'status',
      packageName: 'package_name',
    };
    for (const [k, col] of Object.entries(allowed)) {
      if (patch[k] !== undefined) {
        params.push(patch[k]);
        fields.push(`${col} = $${params.length}`);
      }
    }
    if (fields.length === 0) return this.getAppDetails(id);
    const { rows } = await this.pool.query(
      `UPDATE apps SET ${fields.join(', ')} WHERE id = $1 RETURNING *`,
      params,
    );
    return rows[0] ? mapAppRow(rows[0]) : null;
  }

  async deleteApp(id) {
    const res = await this.pool.query('DELETE FROM apps WHERE id = $1', [id]);
    return res.rowCount > 0;
  }

  async listAppReviews(appId) {
    const { rows } = await this.pool.query(
      `SELECT rv.*, u.username, u.display_name, u.avatar_url
       FROM user_reviews rv
       JOIN users u ON u.id = rv.user_id
       WHERE rv.app_id = $1
       ORDER BY rv.created_at DESC LIMIT 50`,
      [appId],
    );
    return rows.map((r) => ({
      id: r.id,
      userId: r.user_id,
      username: r.username,
      displayName: r.display_name,
      avatarUrl: r.avatar_url,
      appId: r.app_id,
      rating: r.rating,
      title: r.title,
      body: r.body,
      appVersion: r.app_version,
      createdAt: new Date(r.created_at).toISOString(),
      updatedAt: new Date(r.updated_at).toISOString(),
    }));
  }

  async upsertReview({ userId, appId, rating, title, body, appVersion }) {
    const id = randomId('rev');
    const { rows } = await this.pool.query(
      `INSERT INTO user_reviews (id, user_id, app_id, rating, title, body, app_version)
       VALUES ($1, $2, $3, $4, $5, $6, $7)
       ON CONFLICT (user_id, app_id) DO UPDATE SET
         rating = EXCLUDED.rating,
         title = EXCLUDED.title,
         body = EXCLUDED.body,
         app_version = EXCLUDED.app_version,
         updated_at = NOW()
       RETURNING *`,
      [id, userId, appId, rating, title || '', body || '', appVersion || ''],
    );
    return rows[0];
  }

  async deleteReview(reviewId, userId, isAdmin = false) {
    const query = isAdmin
      ? 'DELETE FROM user_reviews WHERE id = $1'
      : 'DELETE FROM user_reviews WHERE id = $1 AND user_id = $2';
    const params = isAdmin ? [reviewId] : [reviewId, userId];
    const res = await this.pool.query(query, params);
    return res.rowCount > 0;
  }

  async listFavorites(userId) {
    const { rows } = await this.pool.query(
      `SELECT a.*, 0 AS avg_rating, 0 AS review_count
       FROM user_favorites f
       JOIN apps a ON a.id = f.app_id
       WHERE f.user_id = $1 AND a.status = 'active'
       ORDER BY f.created_at DESC`,
      [userId],
    );
    return rows.map(mapAppRow);
  }

  async addFavorite(userId, appId) {
    await this.pool.query(
      'INSERT INTO user_favorites (user_id, app_id) VALUES ($1, $2) ON CONFLICT DO NOTHING',
      [userId, appId],
    );
  }

  async removeFavorite(userId, appId) {
    await this.pool.query('DELETE FROM user_favorites WHERE user_id = $1 AND app_id = $2', [userId, appId]);
  }

  async listCollections(userId) {
    const { rows } = await this.pool.query(
      `SELECT c.*, COALESCE(json_agg(ci.app_id) FILTER (WHERE ci.app_id IS NOT NULL), '[]') AS app_ids
       FROM user_collections c
       LEFT JOIN collection_items ci ON ci.collection_id = c.id
       WHERE c.user_id = $1
       GROUP BY c.id
       ORDER BY c.created_at DESC`,
      [userId],
    );
    return rows.map((r) => ({
      id: r.id,
      name: r.name,
      description: r.description,
      isPublic: r.is_public,
      appIds: r.app_ids,
      createdAt: new Date(r.created_at).toISOString(),
    }));
  }

  async createCollection(userId, { name, description, isPublic }) {
    const id = randomId('col');
    const { rows } = await this.pool.query(
      'INSERT INTO user_collections (id, user_id, name, description, is_public) VALUES ($1, $2, $3, $4, $5) RETURNING *',
      [id, userId, name, description || '', Boolean(isPublic)],
    );
    return {
      id: rows[0].id,
      name: rows[0].name,
      description: rows[0].description,
      isPublic: rows[0].is_public,
      appIds: [],
      createdAt: new Date(rows[0].created_at).toISOString(),
    };
  }

  async addToCollection(userId, collectionId, appId) {
    const { rows } = await this.pool.query('SELECT id FROM user_collections WHERE id = $1 AND user_id = $2', [collectionId, userId]);
    if (rows.length === 0) return false;
    await this.pool.query(
      'INSERT INTO collection_items (collection_id, app_id) VALUES ($1, $2) ON CONFLICT DO NOTHING',
      [collectionId, appId],
    );
    return true;
  }

  async removeFromCollection(userId, collectionId, appId) {
    const { rows } = await this.pool.query('SELECT id FROM user_collections WHERE id = $1 AND user_id = $2', [collectionId, userId]);
    if (rows.length === 0) return false;
    await this.pool.query('DELETE FROM collection_items WHERE collection_id = $1 AND app_id = $2', [collectionId, appId]);
    return true;
  }

  async deleteCollection(userId, collectionId) {
    const res = await this.pool.query('DELETE FROM user_collections WHERE id = $1 AND user_id = $2', [collectionId, userId]);
    return res.rowCount > 0;
  }

  async listDownloadHistory(userId) {
    const { rows } = await this.pool.query(
      `SELECT d.*, a.name AS app_name, a.icon_url, a.full_name
       FROM user_download_history d
       JOIN apps a ON a.id = d.app_id
       WHERE d.user_id = $1
       ORDER BY d.downloaded_at DESC LIMIT 50`,
      [userId],
    );
    return rows.map((r) => ({
      id: r.id,
      appId: r.app_id,
      appName: r.app_name,
      fullName: r.full_name,
      iconUrl: r.icon_url,
      version: r.version,
      sha256Verified: r.sha256_verified,
      downloadedAt: new Date(r.downloaded_at).toISOString(),
    }));
  }

  async recordDownload(userId, { appId, version, sha256Verified }) {
    const id = randomId('dl');
    await this.pool.query(
      'INSERT INTO user_download_history (id, user_id, app_id, version, sha256_verified) VALUES ($1, $2, $3, $4, $5)',
      [id, userId, appId, version, Boolean(sha256Verified)],
    );
  }

  async getPreferences(userId) {
    const { rows } = await this.pool.query('SELECT theme_json, settings_json, theme_updated_at_ms, updated_at FROM user_preferences WHERE user_id = $1', [userId]);
    if (rows.length === 0) return { theme: {}, settings: {}, updatedAtMs: null, updatedAt: null };
    return {
      theme: rows[0].theme_json || {},
      settings: rows[0].settings_json || {},
      updatedAtMs: rows[0].theme_updated_at_ms == null ? null : Number(rows[0].theme_updated_at_ms),
      updatedAt: new Date(rows[0].updated_at).toISOString(),
    };
  }

  async savePreferences(userId, { theme, settings, updatedAtMs }) {
    // Latest-wins: purana sync (chhota updatedAtMs) baad mein land
    // hokar cloud theme ko purana nahi kar sakta. Jo field bheja hi
    // nahi gaya woh NULL rehta hai — pehle '{}' bhejkar dusra field
    // chup-chaap mit jaata tha.
    const { rows } = await this.pool.query(
      `INSERT INTO user_preferences (user_id, theme_json, settings_json, theme_updated_at_ms, updated_at)
       VALUES ($1, COALESCE($2::jsonb, '{}'::jsonb), COALESCE($3::jsonb, '{}'::jsonb), $4, NOW())
       ON CONFLICT (user_id) DO UPDATE SET
         theme_json = CASE
           WHEN NOT $5 THEN user_preferences.theme_json
           WHEN EXCLUDED.theme_updated_at_ms IS NOT NULL
            AND user_preferences.theme_updated_at_ms IS NOT NULL
            AND EXCLUDED.theme_updated_at_ms < user_preferences.theme_updated_at_ms
           THEN user_preferences.theme_json
           ELSE EXCLUDED.theme_json END,
         theme_updated_at_ms = GREATEST(
           COALESCE(EXCLUDED.theme_updated_at_ms, 0),
           COALESCE(user_preferences.theme_updated_at_ms, 0)),
         settings_json = CASE WHEN $6 THEN EXCLUDED.settings_json
           ELSE user_preferences.settings_json END,
         updated_at = NOW()
       RETURNING theme_json, settings_json, theme_updated_at_ms, updated_at`,
      [
        userId,
        theme ? JSON.stringify(theme) : null,
        settings ? JSON.stringify(settings) : null,
        updatedAtMs ?? null,
        Boolean(theme),
        Boolean(settings),
      ],
    );
    return {
      theme: rows[0].theme_json,
      settings: rows[0].settings_json,
      updatedAtMs: rows[0].theme_updated_at_ms == null ? null : Number(rows[0].theme_updated_at_ms),
      updatedAt: new Date(rows[0].updated_at).toISOString(),
    };
  }

  async recordSyncRunStart(triggerType) {
    const id = randomId('sync');
    await this.pool.query(
      "INSERT INTO sync_runs (id, trigger_type, status) VALUES ($1, $2, 'running')",
      [id, triggerType],
    );
    return id;
  }

  async recordSyncRunFinish(id, { status, appsDiscovered, appsUpdated, rateLimitRemaining, errorLog }) {
    await this.pool.query(
      `UPDATE sync_runs SET
         status = $2,
         apps_discovered = $3,
         apps_updated = $4,
         rate_limit_remaining = $5,
         error_log = $6,
         finished_at = NOW()
       WHERE id = $1`,
      [id, status, appsDiscovered || 0, appsUpdated || 0, rateLimitRemaining ?? null, errorLog || null],
    );
  }

  async getAdminOverview() {
    const [statsRes, runsRes] = await Promise.all([
      this.pool.query(`
        SELECT
          (SELECT COUNT(*)::int FROM apps WHERE status = 'active') AS total_apps,
          (SELECT COUNT(*)::int FROM apps WHERE status = 'active' AND download_available = TRUE) AS downloadable_apps,
          (SELECT COUNT(*)::int FROM users) AS total_users,
          (SELECT COUNT(*)::int FROM user_reviews) AS total_reviews
      `),
      this.pool.query('SELECT * FROM sync_runs ORDER BY started_at DESC LIMIT 10'),
    ]);
    return {
      stats: statsRes.rows[0],
      recentSyncRuns: runsRes.rows.map((r) => ({
        id: r.id,
        triggerType: r.trigger_type,
        status: r.status,
        appsDiscovered: r.apps_discovered,
        appsUpdated: r.apps_updated,
        rateLimitRemaining: r.rate_limit_remaining,
        errorLog: r.error_log,
        startedAt: new Date(r.started_at).toISOString(),
        finishedAt: r.finished_at ? new Date(r.finished_at).toISOString() : null,
      })),
    };
  }
}

/**
 * In-memory implementation mirroring PgRepository for isolated automated testing.
 */
export class InMemoryRepository {
  constructor() {
    this.users = new Map();
    this.refreshTokens = new Map();
    this.oauthCodes = new Map();
    this.categories = new Map([
      ['tools', { slug: 'tools', name: 'Tools', iconKey: 'build_circle', description: 'Tools', sortOrder: 1 }],
      ['productivity', { slug: 'productivity', name: 'Productivity', iconKey: 'bolt', description: 'Productivity', sortOrder: 2 }],
      ['ai', { slug: 'ai', name: 'AI', iconKey: 'auto_awesome', description: 'AI', sortOrder: 3 }],
      ['customization', { slug: 'customization', name: 'Customization', iconKey: 'palette', description: 'Customization', sortOrder: 4 }],
      ['education', { slug: 'education', name: 'Education', iconKey: 'school', description: 'Education', sortOrder: 5 }],
      ['security', { slug: 'security', name: 'Security', iconKey: 'shield', description: 'Security', sortOrder: 6 }],
      ['photography', { slug: 'photography', name: 'Photography', iconKey: 'photo_camera', description: 'Photography', sortOrder: 7 }],
      ['music', { slug: 'music', name: 'Music', iconKey: 'music_note', description: 'Music', sortOrder: 8 }],
      ['utilities', { slug: 'utilities', name: 'Utilities', iconKey: 'widgets', description: 'Utilities', sortOrder: 9 }],
    ]);
    this.apps = new Map();
    this.releases = new Map();
    this.favorites = new Map();
    this.collections = new Map();
    this.reviews = new Map();
    this.preferences = new Map();
    this.downloadHistory = [];
    this.syncRuns = [];
  }

  async ping() { return true; }

  async listCategories() {
    return [...this.categories.values()].sort((a, b) => a.sortOrder - b.sortOrder);
  }

  async upsertCategory(cat) {
    const saved = {
      slug: cat.slug,
      name: cat.name,
      iconKey: cat.iconKey || 'widgets',
      description: cat.description || '',
      sortOrder: cat.sortOrder ?? 100,
    };
    this.categories.set(saved.slug, saved);
    return saved;
  }

  async deleteCategory(slug) {
    for (const app of this.apps.values()) {
      if (app.category === slug) app.category = 'utilities';
    }
    return this.categories.delete(slug);
  }

  async findUserByEmail(email) {
    for (const u of this.users.values()) {
      if (u.email && u.email.toLowerCase() === email.toLowerCase()) return u;
    }
    return null;
  }

  async findUserByGithubId(githubId) {
    for (const u of this.users.values()) {
      if (u.github_id === String(githubId)) return u;
    }
    return null;
  }

  async findUserById(id) {
    const u = this.users.get(id);
    if (!u) return null;
    return {
      id: u.id,
      email: u.email,
      username: u.username,
      displayName: u.display_name,
      avatarUrl: u.avatar_url,
      role: u.role,
      githubId: u.github_id,
      githubUsername: u.github_username,
      emailVerified: u.email_verified,
      createdAt: u.created_at,
    };
  }

  async getUserEncryptedGithubToken(id) {
    return this.users.get(id)?.encrypted_github_token || null;
  }

  async createUser(input) {
    const id = input.id || randomId('usr');
    const row = {
      id,
      email: input.email || null,
      password_hash: input.passwordHash || null,
      username: input.username,
      display_name: input.displayName,
      avatar_url: input.avatarUrl || null,
      role: input.role || 'user',
      github_id: input.githubId ? String(input.githubId) : null,
      github_username: input.githubUsername || null,
      encrypted_github_token: input.encryptedGithubToken || null,
      email_verified: Boolean(input.emailVerified),
      created_at: new Date().toISOString(),
    };
    this.users.set(id, row);
    return this.findUserById(id);
  }

  async upsertGithubUser(input) {
    const existing = await this.findUserByGithubId(input.githubId);
    if (existing) {
      existing.display_name = input.displayName || existing.display_name;
      existing.avatar_url = input.avatarUrl || existing.avatar_url;
      existing.github_username = input.githubUsername;
      if (input.encryptedGithubToken) existing.encrypted_github_token = input.encryptedGithubToken;
      if (input.role === 'admin') existing.role = 'admin';
      return this.findUserById(existing.id);
    }
    return this.createUser({ ...input, username: input.githubUsername });
  }

  async storeRefreshToken(userId, rawToken, expiresAt) {
    this.refreshTokens.set(sha256Hex(rawToken), { userId, expiresAt: new Date(expiresAt), revoked: false });
  }

  async consumeRefreshToken(rawToken) {
    const rec = this.refreshTokens.get(sha256Hex(rawToken));
    if (!rec || rec.revoked || rec.expiresAt <= new Date()) return null;
    rec.revoked = true;
    return rec.userId;
  }

  async revokeRefreshToken(rawToken) {
    const rec = this.refreshTokens.get(sha256Hex(rawToken));
    if (rec) rec.revoked = true;
  }

  async createOAuthExchangeCode(userId, expiresAt) {
    const code = randomId('ghx');
    this.oauthCodes.set(code, { userId, expiresAt: new Date(expiresAt), used: false });
    return code;
  }

  async consumeOAuthExchangeCode(code) {
    const rec = this.oauthCodes.get(code);
    if (!rec || rec.used || rec.expiresAt <= new Date()) return null;
    rec.used = true;
    return rec.userId;
  }

  _appStats(appId) {
    const revs = [...this.reviews.values()].filter((r) => r.appId === appId);
    const avgRating = revs.length ? Number((revs.reduce((s, r) => s + r.rating, 0) / revs.length).toFixed(2)) : 0;
    return { avgRating, reviewCount: revs.length };
  }

  async upsertAppWithReleases(appData, releases = []) {
    const id = appData.id || appData.fullName.toLowerCase().replace(/[^a-z0-9]+/g, '-');
    const prev = this.apps.get(id);
    const saved = {
      id,
      githubOwner: appData.githubOwner,
      githubRepo: appData.githubRepo,
      fullName: appData.fullName,
      packageName: appData.packageName ?? prev?.packageName ?? null,
      name: appData.name,
      tagline: appData.tagline || '',
      description: appData.description || '',
      category: prev?.category && prev.category !== 'utilities' ? prev.category : (appData.category || 'utilities'),
      developerName: appData.developerName,
      developerUrl: appData.developerUrl,
      developerAvatarUrl: appData.developerAvatarUrl || null,
      iconUrl: appData.iconUrl || null,
      screenshots: appData.screenshots || [],
      videoUrl: appData.videoUrl || prev?.videoUrl || null,
      license: appData.license || null,
      stars: appData.stars || 0,
      forks: appData.forks || 0,
      openIssues: appData.openIssues || 0,
      topics: appData.topics || [],
      homepageUrl: appData.homepageUrl || null,
      repoUrl: appData.repoUrl,
      latestVersion: appData.latestVersion || null,
      latestTag: appData.latestTag || null,
      releaseDate: appData.releaseDate || null,
      repoUpdatedAt: appData.repoUpdatedAt || null,
      apkDownloadUrl: appData.apkDownloadUrl || null,
      apkFileName: appData.apkFileName || null,
      apkSizeBytes: appData.apkSizeBytes || 0,
      apkSha256: appData.apkSha256 || null,
      minSdk: appData.minSdk ?? prev?.minSdk ?? null,
      targetSdk: appData.targetSdk ?? prev?.targetSdk ?? null,
      permissions: (appData.permissions?.length ? appData.permissions : prev?.permissions) || [],
      changelog: appData.changelog || '',
      downloadAvailable: Boolean(appData.downloadAvailable),
      isFeatured: Boolean(prev?.isFeatured || appData.isFeatured),
      isHiddenGem: Boolean(prev?.isHiddenGem || appData.isHiddenGem),
      isDevPick: Boolean(prev?.isDevPick || appData.isDevPick),
      discoveryBucket: appData.discoveryBucket || 'curated',
      discoveredAt: prev?.discoveredAt || appData.discoveredAt || new Date().toISOString(),
      lastSyncedAt: new Date().toISOString(),
      status: prev?.status || appData.status || 'active',
    };
    this.apps.set(id, saved);
    this.releases.set(id, releases);
    return { ...saved, ...this._appStats(id) };
  }

  _allActive() {
    return [...this.apps.values()]
      .filter((a) => a.status === 'active')
      .map((a) => ({ ...a, ...this._appStats(a.id) }));
  }

  async getFeed() {
    const active = this._allActive();
    const byStars = [...active].sort((a, b) => b.stars - a.stars);
    return {
      spotlight: byStars.filter((a) => a.isFeatured).slice(0, 8),
      dailyRadar: [...active].sort((a, b) => (b.discoveredAt || '').localeCompare(a.discoveredAt || '')).slice(0, 15),
      recentlyReleased: [...active].filter((a) => a.releaseDate).sort((a, b) => (b.releaseDate || '').localeCompare(a.releaseDate || '')).slice(0, 15),
      recentlyUpdated: [...active].sort((a, b) => (b.repoUpdatedAt || b.lastSyncedAt).localeCompare(a.repoUpdatedAt || a.lastSyncedAt)).slice(0, 15),
      trending: byStars.filter((a) => a.downloadAvailable).slice(0, 15),
      popular: byStars.slice(0, 15),
      hiddenGems: byStars.filter((a) => a.isHiddenGem).slice(0, 12),
      devPicks: byStars.filter((a) => a.isDevPick).slice(0, 12),
      categories: await this.listCategories(),
    };
  }

  async queryApps(filters = {}) {
    let list = this._allActive();
    if (filters.q) {
      const q = filters.q.toLowerCase();
      list = list.filter((a) =>
        [a.name, a.fullName, a.tagline, a.description, a.developerName].some((f) =>
          (f || '').toLowerCase().includes(q),
        ),
      );
    }
    if (filters.category) list = list.filter((a) => a.category === filters.category);
    if (filters.license) list = list.filter((a) => (a.license || '').toLowerCase() === filters.license.toLowerCase());
    if (filters.maxSizeMb > 0) list = list.filter((a) => a.apkSizeBytes > 0 && a.apkSizeBytes <= filters.maxSizeMb * 1024 * 1024);
    if (filters.minSdk > 0) list = list.filter((a) => a.minSdk == null || a.minSdk <= filters.minSdk);
    if (filters.downloadableOnly) list = list.filter((a) => a.downloadAvailable);

    if (filters.sort === 'latest') list.sort((a, b) => (b.releaseDate || '').localeCompare(a.releaseDate || ''));
    else if (filters.sort === 'updated') list.sort((a, b) => (b.repoUpdatedAt || '').localeCompare(a.repoUpdatedAt || ''));
    else if (filters.sort === 'rating') list.sort((a, b) => b.avgRating - a.avgRating || b.stars - a.stars);
    else list.sort((a, b) => b.stars - a.stars);

    const limit = Math.min(Math.max(Number(filters.limit || 24), 1), 60);
    const page = Math.max(Number(filters.page || 1), 1);
    return { items: list.slice((page - 1) * limit, page * limit), total: list.length, page, limit };
  }

  async getAppDetails(idOrFullName) {
    const found = [...this.apps.values()].find(
      (a) => a.id === idOrFullName || a.fullName.toLowerCase() === idOrFullName.toLowerCase(),
    );
    if (!found) return null;
    const stats = this._appStats(found.id);
    const similarApps = this._allActive()
      .filter((a) => a.category === found.category && a.id !== found.id)
      .slice(0, 6);
    const reviews = await this.listAppReviews(found.id);
    return { ...found, ...stats, releases: this.releases.get(found.id) || [], similarApps, reviews };
  }

  async updateAppFlags(id, patch) {
    const app = this.apps.get(id);
    if (!app) return null;
    Object.assign(app, patch);
    return { ...app, ...this._appStats(id) };
  }

  async deleteApp(id) {
    return this.apps.delete(id);
  }

  async listAppReviews(appId) {
    return [...this.reviews.values()].filter((r) => r.appId === appId);
  }

  async upsertReview({ userId, appId, rating, title, body, appVersion }) {
    const key = `${userId}:${appId}`;
    const user = await this.findUserById(userId);
    const prev = this.reviews.get(key);
    const rec = {
      id: prev?.id || randomId('rev'),
      userId,
      username: user?.username || 'user',
      displayName: user?.displayName || 'User',
      avatarUrl: user?.avatarUrl || null,
      appId,
      rating,
      title: title || '',
      body: body || '',
      appVersion: appVersion || '',
      createdAt: prev?.createdAt || new Date().toISOString(),
      updatedAt: new Date().toISOString(),
    };
    this.reviews.set(key, rec);
    return rec;
  }

  async deleteReview(reviewId, userId, isAdmin = false) {
    for (const [k, r] of this.reviews.entries()) {
      if (r.id === reviewId && (isAdmin || r.userId === userId)) {
        this.reviews.delete(k);
        return true;
      }
    }
    return false;
  }

  async listFavorites(userId) {
    const set = this.favorites.get(userId) || new Set();
    return [...set].map((id) => this.apps.get(id)).filter(Boolean);
  }

  async addFavorite(userId, appId) {
    if (!this.favorites.has(userId)) this.favorites.set(userId, new Set());
    this.favorites.get(userId).add(appId);
  }

  async removeFavorite(userId, appId) {
    this.favorites.get(userId)?.delete(appId);
  }

  async listCollections(userId) {
    return [...this.collections.values()].filter((c) => c.userId === userId);
  }

  async createCollection(userId, { name, description, isPublic }) {
    const col = {
      id: randomId('col'),
      userId,
      name,
      description: description || '',
      isPublic: Boolean(isPublic),
      appIds: [],
      createdAt: new Date().toISOString(),
    };
    this.collections.set(col.id, col);
    return col;
  }

  async addToCollection(userId, collectionId, appId) {
    const col = this.collections.get(collectionId);
    if (!col || col.userId !== userId) return false;
    if (!col.appIds.includes(appId)) col.appIds.push(appId);
    return true;
  }

  async removeFromCollection(userId, collectionId, appId) {
    const col = this.collections.get(collectionId);
    if (!col || col.userId !== userId) return false;
    col.appIds = col.appIds.filter((id) => id !== appId);
    return true;
  }

  async deleteCollection(userId, collectionId) {
    const col = this.collections.get(collectionId);
    if (!col || col.userId !== userId) return false;
    return this.collections.delete(collectionId);
  }

  async listDownloadHistory(userId) {
    return this.downloadHistory.filter((d) => d.userId === userId);
  }

  async recordDownload(userId, { appId, version, sha256Verified }) {
    const app = this.apps.get(appId);
    this.downloadHistory.unshift({
      id: randomId('dl'),
      userId,
      appId,
      appName: app?.name || appId,
      fullName: app?.fullName || appId,
      iconUrl: app?.iconUrl || null,
      version,
      sha256Verified: Boolean(sha256Verified),
      downloadedAt: new Date().toISOString(),
    });
  }

  async getPreferences(userId) {
    return this.preferences.get(userId) || { theme: {}, settings: {}, updatedAtMs: null, updatedAt: null };
  }

  async savePreferences(userId, { theme, settings, updatedAtMs }) {
    const prev = this.preferences.get(userId);
    const staleTheme = theme && updatedAtMs != null
      && prev?.updatedAtMs != null && updatedAtMs < prev.updatedAtMs;
    const saved = {
      theme: staleTheme ? prev.theme : (theme || prev?.theme || {}),
      settings: settings || prev?.settings || {},
      updatedAtMs: Math.max(updatedAtMs || 0, prev?.updatedAtMs || 0) || null,
      updatedAt: new Date().toISOString(),
    };
    this.preferences.set(userId, saved);
    return saved;
  }

  async recordSyncRunStart(triggerType) {
    const id = randomId('sync');
    this.syncRuns.unshift({ id, triggerType, status: 'running', appsDiscovered: 0, appsUpdated: 0, startedAt: new Date().toISOString() });
    return id;
  }

  async recordSyncRunFinish(id, result) {
    const run = this.syncRuns.find((r) => r.id === id);
    if (run) Object.assign(run, result, { finishedAt: new Date().toISOString() });
  }

  async getAdminOverview() {
    const active = this._allActive();
    return {
      stats: {
        total_apps: active.length,
        downloadable_apps: active.filter((a) => a.downloadAvailable).length,
        total_users: this.users.size,
        total_reviews: this.reviews.size,
      },
      recentSyncRuns: this.syncRuns.slice(0, 10),
    };
  }
}
