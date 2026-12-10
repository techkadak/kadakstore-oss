import fs from 'node:fs/promises';
import path from 'node:path';
import { REPO_ROOT } from '../config.js';
import {
  classifyCategory,
  cleanVersionString,
  extractMediaFromMarkdown,
  extractPlayStoreUrl,
  extractSha256FromReleaseBody,
  pickApkAssets,
  scoreApkAsset,
} from './githubParsers.js';

export {
  classifyCategory,
  cleanVersionString,
  extractMediaFromMarkdown,
  extractPlayStoreUrl,
  extractSha256FromReleaseBody,
  pickApkAssets,
  scoreApkAsset,
};

export class GitHubDiscoveryService {
  constructor(db, config, fetchImpl = fetch) {
    this.db = db;
    this.config = config;
    this.fetch = fetchImpl;
    this.etagCache = new Map();
    this.lastRateLimit = { remaining: null, limit: null, resetAt: null };
  }

  async ghGet(apiPath, { accept = 'application/vnd.github+json', rawText = false, token = null } = {}) {
    const url = apiPath.startsWith('http') ? apiPath : `https://api.github.com${apiPath}`;
    const headers = {
      Accept: accept,
      'User-Agent': 'KadakStore-OSS/1.0 (+https://github.com/techkadak/kadakstore-oss)',
    };
    const authToken = token || this.config.githubToken;
    if (authToken) {
      headers.Authorization = `Bearer ${authToken}`;
    }

    const cached = this.etagCache.get(url);
    if (cached?.etag) {
      headers['If-None-Match'] = cached.etag;
    }

    const res = await this.fetch(url, { headers });
    const rem = res.headers.get('x-ratelimit-remaining');
    const lim = res.headers.get('x-ratelimit-limit');
    const reset = res.headers.get('x-ratelimit-reset');
    if (rem != null) {
      this.lastRateLimit = {
        remaining: Number(rem),
        limit: lim != null ? Number(lim) : null,
        resetAt: reset ? new Date(Number(reset) * 1000).toISOString() : null,
      };
    }

    if (res.status === 304 && cached) {
      return cached.data;
    }
    if (res.status === 404) return null;
    if (!res.ok) {
      const bodyText = await res.text().catch(() => '');
      const err = new Error(`GitHub API ${res.status} on ${apiPath}: ${bodyText.slice(0, 200)}`);
      err.statusCode = res.status;
      throw err;
    }

    const data = rawText ? await res.text() : await res.json();
    const etag = res.headers.get('etag');
    if (etag) {
      this.etagCache.set(url, { etag, data });
    }
    return data;
  }

  async fetchFastlaneMedia(owner, repo) {
    const list = await this.ghGet(
      `/repos/${owner}/${repo}/contents/fastlane/metadata/android/en-US/images/phoneScreenshots`,
    );
    if (!Array.isArray(list)) return [];
    return list
      .filter((item) => item.type === 'file' && /\.(png|jpe?g|webp)$/i.test(item.name || ''))
      .slice(0, 8)
      .map((item) => item.download_url)
      .filter(Boolean);
  }

  async fetchAndNormalizeRepo(fullName, hints = {}) {
    const [owner, repoName] = fullName.split('/');
    const repo = await this.ghGet(`/repos/${owner}/${repoName}`);
    if (!repo || repo.archived) return null;

    const [releasesRaw, readmeRaw, fastlaneShots] = await Promise.all([
      this.ghGet(`/repos/${owner}/${repoName}/releases?per_page=8`),
      this.ghGet(`/repos/${owner}/${repoName}/readme`, {
        accept: 'application/vnd.github.raw+json',
        rawText: true,
      }).catch(() => null),
      this.fetchFastlaneMedia(owner, repoName).catch(() => []),
    ]);

    const releasesList = Array.isArray(releasesRaw) ? releasesRaw.filter((r) => !r.draft) : [];
    const normalizedReleases = releasesList.map((rel) => {
      const { primary, allApks } = pickApkAssets(rel);
      return {
        tagName: rel.tag_name,
        versionName: cleanVersionString(rel.tag_name),
        releaseNotes: rel.body || '',
        publishedAt: rel.published_at,
        primaryApk: primary,
        assets: allApks,
      };
    });

    const latestWithApk = normalizedReleases.find((r) => r.primaryApk) || normalizedReleases[0] || null;
    const primaryApk = latestWithApk?.primaryApk || null;

    const { screenshots: mdShots, videoUrl } = extractMediaFromMarkdown(
      readmeRaw,
      owner,
      repoName,
      repo.default_branch || 'main',
    );
    const screenshots = [...new Set([...fastlaneShots, ...mdShots])].slice(0, 10);

    const licenseSpdx =
      repo.license?.spdx_id && repo.license.spdx_id !== 'NOASSERTION' ? repo.license.spdx_id : null;

    return {
      appData: {
        githubOwner: owner,
        githubRepo: repoName,
        fullName: repo.full_name,
        name: repo.name,
        tagline: repo.description || `${repo.name} open-source Android project`,
        description: readmeRaw ? readmeRaw.slice(0, 16_000) : repo.description || '',
        category: classifyCategory(repo, hints.category),
        developerName: repo.owner?.login || owner,
        developerUrl: repo.owner?.html_url || `https://github.com/${owner}`,
        developerAvatarUrl: repo.owner?.avatar_url || null,
        iconUrl: repo.owner?.avatar_url || null,
        screenshots,
        videoUrl,
        license: licenseSpdx,
        stars: repo.stargazers_count || 0,
        forks: repo.forks_count || 0,
        openIssues: repo.open_issues_count || 0,
        topics: Array.isArray(repo.topics) ? repo.topics : [],
        homepageUrl: repo.homepage || null,
        repoUrl: repo.html_url,
        latestVersion: latestWithApk?.versionName || null,
        latestTag: latestWithApk?.tagName || null,
        releaseDate: latestWithApk?.publishedAt || null,
        repoUpdatedAt: repo.pushed_at || repo.updated_at,
        apkDownloadUrl: primaryApk?.downloadUrl || null,
        apkFileName: primaryApk?.name || null,
        apkSizeBytes: primaryApk?.sizeBytes || 0,
        apkSha256: primaryApk?.sha256 || null,
        changelog: latestWithApk?.releaseNotes || '',
        downloadAvailable: Boolean(primaryApk?.downloadUrl),
        isFeatured: Boolean(hints.featured),
        isHiddenGem: Boolean(hints.hiddenGem || (repo.stargazers_count >= 25 && repo.stargazers_count <= 450 && primaryApk)),
        isDevPick: Boolean(hints.devPick),
        discoveryBucket: hints.bucket || 'daily',
      },
      releases: normalizedReleases.map(({ primaryApk: _p, ...rest }) => rest),
    };
  }

  async syncSingleRepo(fullName, hints = {}) {
    const bundle = await this.fetchAndNormalizeRepo(fullName, hints);
    if (!bundle) return null;
    return this.db.upsertAppWithReleases(bundle.appData, bundle.releases);
  }

  async runDiscoverySync({ triggerType = 'manual', maxDailyDiscoveries = 15 } = {}) {
    const syncId = await this.db.recordSyncRunStart(triggerType);
    let appsDiscovered = 0;
    let appsUpdated = 0;
    const errors = [];

    try {
      const curatedRaw = await fs.readFile(path.join(REPO_ROOT, 'catalog', 'curated_repos.json'), 'utf8');
      const curated = JSON.parse(curatedRaw);

      for (const item of curated) {
        try {
          const saved = await this.syncSingleRepo(item.repo, {
            category: item.category,
            featured: item.featured,
            hiddenGem: item.hiddenGem,
            devPick: item.devPick,
            bucket: 'curated',
          });
          if (saved) appsUpdated += 1;
        } catch (err) {
          errors.push(`${item.repo}: ${err.message}`);
        }
      }

      const queriesRaw = await fs.readFile(path.join(REPO_ROOT, 'catalog', 'discovery_queries.json'), 'utf8');
      const querySpec = JSON.parse(queriesRaw);
      const seenRepos = new Set(curated.map((c) => c.repo.toLowerCase()));

      const sinceDate = new Date(Date.now() - 14 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
      for (const qCfg of querySpec.queries || []) {
        if (appsDiscovered >= maxDailyDiscoveries) break;
        try {
          const finalQuery = qCfg.q.includes('pushed:') ? qCfg.q : `${qCfg.q} pushed:>=${sinceDate}`;
          const searchUrl = `/search/repositories?q=${encodeURIComponent(finalQuery)}&sort=${qCfg.sort || 'updated'}&per_page=${qCfg.perPage || 12}`;
          const searchRes = await this.ghGet(searchUrl);
          const items = Array.isArray(searchRes?.items) ? searchRes.items : [];
          for (const candidate of items) {
            if (appsDiscovered >= maxDailyDiscoveries) break;
            if (!candidate.full_name || seenRepos.has(candidate.full_name.toLowerCase())) continue;
            seenRepos.add(candidate.full_name.toLowerCase());
            try {
              const saved = await this.syncSingleRepo(candidate.full_name, {
                bucket: qCfg.name === 'hidden_gems' ? 'hidden_gem' : 'daily',
                hiddenGem: qCfg.name === 'hidden_gems',
              });
              if (saved && saved.downloadAvailable) {
                appsDiscovered += 1;
              }
            } catch (err) {
              errors.push(`${candidate.full_name}: ${err.message}`);
            }
          }
        } catch (err) {
          errors.push(`query:${qCfg.name}: ${err.message}`);
        }
      }

      await this.db.recordSyncRunFinish(syncId, {
        status: errors.length > 0 && appsDiscovered + appsUpdated === 0 ? 'failed' : 'completed',
        appsDiscovered,
        appsUpdated,
        rateLimitRemaining: this.lastRateLimit.remaining,
        errorLog: errors.length ? errors.slice(0, 10).join('\n') : null,
      });

      return { syncId, appsDiscovered, appsUpdated, errors, rateLimit: this.lastRateLimit };
    } catch (err) {
      await this.db.recordSyncRunFinish(syncId, {
        status: 'failed',
        appsDiscovered,
        appsUpdated,
        rateLimitRemaining: this.lastRateLimit.remaining,
        errorLog: err.message,
      });
      throw err;
    }
  }
}
