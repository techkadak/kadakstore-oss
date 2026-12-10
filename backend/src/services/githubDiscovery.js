import fs from 'node:fs/promises';
import path from 'node:path';
import { REPO_ROOT } from '../config.js';

const CATEGORY_KEYWORDS = [
  { slug: 'ai', keywords: ['ai', 'llm', 'gpt', 'ollama', 'llama', 'whisper', 'ml', 'neural', 'gemini', 'openai'] },
  { slug: 'security', keywords: ['password', '2fa', 'totp', 'otp', 'vpn', 'firewall', 'dns', 'encrypt', 'privacy', 'vault', 'auth', 'keepass', 'aegis'] },
  { slug: 'music', keywords: ['music', 'audio', 'podcast', 'mp3', 'flac', 'subsonic', 'spotify', 'youtube-music', 'radio', 'player', 'lyrics'] },
  { slug: 'photography', keywords: ['camera', 'photo', 'gallery', 'raw', 'exif', 'image-editor'] },
  { slug: 'education', keywords: ['flashcard', 'study', 'learn', 'anki', 'dictionary', 'language', 'school', 'math', 'ebook'] },
  { slug: 'customization', keywords: ['launcher', 'wallpaper', 'theme', 'icon-pack', 'weather', 'island', 'widget', 'material-you'] },
  { slug: 'productivity', keywords: ['note', 'notes', 'pdf', 'markdown', 'rss', 'reader', 'todo', 'task', 'calendar', 'share', 'localsend', 'office'] },
  { slug: 'tools', keywords: ['package', 'installer', 'apk', 'terminal', 'ssh', 'git', 'adb', 'debug', 'developer', 'obtainium', 'fdroid'] },
];

export function classifyCategory(repo, hintCategory = null) {
  if (hintCategory) return hintCategory;
  const haystack = [
    repo.name || '',
    repo.description || '',
    ...(Array.isArray(repo.topics) ? repo.topics : []),
  ]
    .join(' ')
    .toLowerCase();

  for (const rule of CATEGORY_KEYWORDS) {
    if (rule.keywords.some((kw) => haystack.includes(kw))) {
      return rule.slug;
    }
  }
  return 'utilities';
}

export function extractSha256FromReleaseBody(body, apkFileName = '') {
  if (!body) return null;
  const text = String(body);
  if (apkFileName) {
    const escaped = apkFileName.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const pairedBefore = new RegExp(`([a-fA-F0-9]{64})\\s+[\\*]?${escaped}`, 'i').exec(text);
    if (pairedBefore) return pairedBefore[1].toLowerCase();
    const pairedAfter = new RegExp(`${escaped}[^\\n]*?([a-fA-F0-9]{64})`, 'i').exec(text);
    if (pairedAfter) return pairedAfter[1].toLowerCase();
  }
  const labeled = /sha-?256\s*[:=]\s*`?([a-fA-F0-9]{64})`?/i.exec(text);
  if (labeled) return labeled[1].toLowerCase();
  return null;
}

export function scoreApkAsset(name = '') {
  const lower = name.toLowerCase();
  if (!lower.endsWith('.apk')) return -1;
  let score = 10;
  if (lower.includes('arm64-v8a') || lower.includes('arm64')) score += 50;
  else if (lower.includes('universal')) score += 45;
  else if (lower.includes('armeabi-v7a')) score += 20;
  else if (lower.includes('x86')) score -= 10;
  if (lower.includes('release') || lower.includes('signed')) score += 15;
  if (lower.includes('debug') || lower.includes('unsigned') || lower.includes('foss-debug')) score -= 30;
  return score;
}

export function pickApkAssets(release) {
  const rawAssets = Array.isArray(release?.assets) ? release.assets : [];
  const apks = rawAssets
    .filter((a) => typeof a?.name === 'string' && a.name.toLowerCase().endsWith('.apk'))
    .map((a) => {
      const digestMatch = typeof a.digest === 'string' ? /^sha256:([a-fA-F0-9]{64})$/i.exec(a.digest) : null;
      const bodyHash = extractSha256FromReleaseBody(release.body, a.name);
      return {
        name: a.name,
        downloadUrl: a.browser_download_url,
        sizeBytes: Number(a.size || 0),
        contentType: a.content_type || 'application/vnd.android.package-archive',
        sha256: digestMatch ? digestMatch[1].toLowerCase() : bodyHash,
        score: scoreApkAsset(a.name),
      };
    })
    .sort((a, b) => b.score - a.score);

  return {
    primary: apks[0] || null,
    allApks: apks.map(({ score: _score, ...rest }) => rest),
  };
}

export function extractMediaFromMarkdown(markdown, owner, repo, branch = 'main') {
  if (!markdown) return { screenshots: [], videoUrl: null };
  const screenshots = [];
  let videoUrl = null;

  const resolveUrl = (raw) => {
    if (!raw) return null;
    const trimmed = raw.trim().replace(/^<|>$/g, '');
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed.replace('github.com/', 'raw.githubusercontent.com/').replace('/blob/', '/');
    }
    const clean = trimmed.replace(/^\.?\//, '');
    return `https://raw.githubusercontent.com/${owner}/${repo}/${branch}/${clean}`;
  };

  const isUsefulImage = (url) => {
    if (!url) return false;
    const lower = url.toLowerCase();
    if (
      lower.includes('shields.io') ||
      lower.includes('badge') ||
      lower.includes('github.com/workflows') ||
      lower.includes('actions/workflows') ||
      lower.includes('ko-fi.com') ||
      lower.includes('buymeacoffee') ||
      lower.includes('paypal') ||
      lower.includes('patreon') ||
      lower.includes('liberapay') ||
      lower.includes('weblate') ||
      lower.includes('star-history') ||
      lower.endsWith('.svg')
    ) {
      return false;
    }
    return /\.(png|jpg|jpeg|webp|gif)(\?.*)?$/i.test(lower) || lower.includes('user-images.githubusercontent.com') || lower.includes('github.com/user-attachments/assets');
  };

  const mdImgRegex = /!\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)/g;
  const htmlImgRegex = /<img[^>]+src=["']([^"']+)["']/gi;
  const videoRegex = /(https?:\/\/[^\s"'<>]+\.(?:mp4|webm))(?:\?[^\s"'<>]*)?/gi;

  for (const regex of [mdImgRegex, htmlImgRegex]) {
    let match;
    while ((match = regex.exec(markdown)) !== null) {
      const resolved = resolveUrl(match[1]);
      if (isUsefulImage(resolved) && !screenshots.includes(resolved)) {
        screenshots.push(resolved);
      }
      if (screenshots.length >= 10) break;
    }
  }

  const videoMatch = videoRegex.exec(markdown);
  if (videoMatch) {
    videoUrl = videoMatch[1];
  }

  return { screenshots, videoUrl };
}

export function cleanVersionString(tag = '') {
  return String(tag).trim().replace(/^v(?=\d)/i, '') || '0.0.0';
}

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
