#!/usr/bin/env node
/**
 * Fetches real, live open-source Android apps (both new daily GitHub releases
 * and classic Play-Store-available open-source apps) into catalog/daily-radar.json.
 */
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  classifyCategory,
  cleanVersionString,
  extractMediaFromMarkdown,
  extractPlayStoreUrl,
  pickApkAssets,
} from '../backend/src/services/githubParsers.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(__dirname, '..');
const TOKEN = process.env.GITHUB_TOKEN || '';

async function ghGet(apiPath, { accept = 'application/vnd.github+json', raw = false } = {}) {
  const url = apiPath.startsWith('http') ? apiPath : `https://api.github.com${apiPath}`;
  const headers = {
    Accept: accept,
    'User-Agent': 'KadakStore-OSS-DailyRadar/1.1',
  };
  if (TOKEN) headers.Authorization = `Bearer ${TOKEN}`;
  const res = await fetch(url, { headers });
  if (res.status === 404) return null;
  if (!res.ok) {
    throw new Error(`GitHub ${res.status} on ${apiPath}`);
  }
  return raw ? res.text() : res.json();
}

async function hydrateRepo(fullName, hints = {}) {
  const [owner, repoName] = fullName.split('/');
  const repo = await ghGet(`/repos/${owner}/${repoName}`);
  if (!repo || repo.archived) return null;

  const [releasesRaw, readmeRaw] = await Promise.all([
    ghGet(`/repos/${owner}/${repoName}/releases?per_page=5`).catch(() => []),
    ghGet(`/repos/${owner}/${repoName}/readme`, {
      accept: 'application/vnd.github.raw+json',
      raw: true,
    }).catch(() => null),
  ]);

  const releasesList = Array.isArray(releasesRaw) ? releasesRaw.filter((r) => !r.draft) : [];
  const releases = releasesList.map((rel) => {
    const { primary, allApks } = pickApkAssets(rel);
    return {
      tagName: rel.tag_name,
      versionName: cleanVersionString(rel.tag_name),
      releaseNotes: (rel.body || '').slice(0, 4000),
      publishedAt: rel.published_at,
      primaryApk: primary,
      assets: allApks,
    };
  });

  const latestWithApk = releases.find((r) => r.primaryApk) || releases[0] || null;
  const primaryApk = latestWithApk?.primaryApk || null;
  const playStoreUrl = extractPlayStoreUrl(readmeRaw, repo.homepage, hints.playStoreId || null);

  if (hints.requireApkOrPlay && !primaryApk && !playStoreUrl) {
    return null;
  }

  const media = extractMediaFromMarkdown(readmeRaw, owner, repoName, repo.default_branch || 'main');
  const spdx = repo.license?.spdx_id && repo.license.spdx_id !== 'NOASSERTION' ? repo.license.spdx_id : null;
  const playPkg = playStoreUrl ? new URL(playStoreUrl).searchParams.get('id') : null;

  return {
    id: fullName.toLowerCase().replace(/[^a-z0-9]+/g, '-'),
    githubOwner: owner,
    githubRepo: repoName,
    fullName: repo.full_name,
    packageName: hints.playStoreId || playPkg || null,
    name: repo.name,
    tagline: repo.description || '',
    description: readmeRaw ? readmeRaw.slice(0, 8000) : repo.description || '',
    category: classifyCategory(repo, hints.category),
    developerName: repo.owner?.login || owner,
    developerUrl: repo.owner?.html_url || `https://github.com/${owner}`,
    developerAvatarUrl: repo.owner?.avatar_url || null,
    iconUrl: repo.owner?.avatar_url || null,
    screenshots: media.screenshots.slice(0, 6),
    videoUrl: media.videoUrl,
    license: spdx,
    stars: repo.stargazers_count || 0,
    forks: repo.forks_count || 0,
    openIssues: repo.open_issues_count || 0,
    topics: Array.isArray(repo.topics) ? repo.topics : [],
    homepageUrl: repo.homepage || null,
    playStoreUrl,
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
    isHiddenGem: Boolean(hints.hiddenGem || (repo.stargazers_count >= 20 && repo.stargazers_count <= 450 && primaryApk)),
    isDevPick: Boolean(hints.devPick),
    discoveryBucket: hints.bucket || 'daily',
    discoveredAt: hints.discoveredAt || new Date().toISOString(),
    releases: releases.map(({ primaryApk: _p, ...rest }) => rest),
  };
}

async function main() {
  const outPath = path.join(REPO_ROOT, 'catalog', 'daily-radar.json');
  let previousApps = [];
  try {
    const existing = JSON.parse(await fs.readFile(outPath, 'utf8'));
    if (Array.isArray(existing?.apps)) previousApps = existing.apps;
  } catch {
    // first run
  }
  const prevByRepo = new Map(previousApps.map((a) => [String(a.fullName).toLowerCase(), a]));

  const curated = JSON.parse(await fs.readFile(path.join(REPO_ROOT, 'catalog', 'curated_repos.json'), 'utf8'));
  const results = [];
  const seen = new Set();

  // 1. Hydrate all curated new + classic + Play-Store-available open-source apps
  for (const item of curated) {
    try {
      const prev = prevByRepo.get(item.repo.toLowerCase());
      const app = await hydrateRepo(item.repo, {
        category: item.category,
        featured: item.featured,
        hiddenGem: item.hiddenGem,
        devPick: item.devPick,
        playStoreId: item.playStoreId,
        bucket: 'curated',
        discoveredAt: prev?.discoveredAt,
      });
      if (app && seen.add(app.fullName.toLowerCase())) {
        results.push(app);
      }
    } catch (err) {
      console.warn(`[DailyRadar] Skipping curated ${item.repo}: ${err.message}`);
    }
  }

  // 2. Discover 15 NEW apps daily (combining recent GitHub pushes AND popular older Android apps not yet indexed)
  const sinceDate = new Date(Date.now() - 14 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
  const queries = [
    `topic:android-app archived:false fork:false stars:>=15 pushed:>=${sinceDate}`,
    `topic:android topic:open-source archived:false fork:false stars:>=20 pushed:>=${sinceDate}`,
    `topic:jetpack-compose topic:android archived:false fork:false stars:>=15 pushed:>=${sinceDate}`,
    `topic:flutter topic:android archived:false fork:false stars:>=15 pushed:>=${sinceDate}`,
    `topic:android-app archived:false fork:false stars:>=400`,
    `topic:foss-android archived:false fork:false stars:>=30`,
  ];

  let dailyDiscoveredNew = 0;
  for (const q of queries) {
    if (dailyDiscoveredNew >= 15) break;
    const sortMode = q.includes('stars:>=400') ? 'stars' : 'updated';
    try {
      const search = await ghGet(
        `/search/repositories?q=${encodeURIComponent(q)}&sort=${sortMode}&per_page=20`,
      );
      for (const candidate of search?.items || []) {
        if (dailyDiscoveredNew >= 15) break;
        const key = candidate.full_name?.toLowerCase();
        if (!key || seen.has(key) || prevByRepo.has(key)) continue;
        seen.add(key);
        try {
          const app = await hydrateRepo(candidate.full_name, {
            bucket: 'daily',
            requireApkOrPlay: true,
          });
          if (app) {
            results.push(app);
            dailyDiscoveredNew += 1;
          }
        } catch {
          // skip
        }
      }
    } catch (err) {
      console.warn(`[DailyRadar] Search error: ${err.message}`);
    }
  }

  // 3. Refresh & retain previous daily discoveries (up to 90 total apps in catalog)
  for (const oldApp of previousApps) {
    if (results.length >= 90) break;
    const key = String(oldApp.fullName || '').toLowerCase();
    if (!key || seen.has(key)) continue;
    seen.add(key);
    try {
      const refreshed = await hydrateRepo(oldApp.fullName, {
        bucket: 'daily',
        discoveredAt: oldApp.discoveredAt,
        requireApkOrPlay: true,
      });
      if (refreshed) results.push(refreshed);
    } catch {
      results.push(oldApp);
    }
  }

  const payload = {
    generatedAt: new Date().toISOString(),
    totalApps: results.length,
    dailyNewApps: dailyDiscoveredNew,
    apps: results,
  };
  await fs.writeFile(outPath, JSON.stringify(payload, null, 2));
  console.log(`Generated ${outPath}: total=${results.length}, newToday=${dailyDiscoveredNew}`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
