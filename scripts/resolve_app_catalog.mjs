#!/usr/bin/env node
// KadakStore premium update Phase 2 — catalog resolve script.
//
// catalog/app-catalog.json (scripts/build_app_catalog.mjs se banta hai) ki
// github/fdroid entries ke liye asal APK jaankari bharta hai:
//   github -> GitHub API /repos/{owner}/{repo}/releases se latest stable
//             (na mile toh prerelease) release ka asal APK asset:
//             url, size bytes, version/tag, release date, changelog, sha256
//             (asset digest ya release notes se, jahan mile).
//             API rate-limit ho jaye toh official github.com release page
//             (releases/latest + expanded_assets + releases.atom) se wahi
//             asal jaankari li jaati hai; size asset URL ke HEAD
//             content-length se exact bytes mein milta hai.
//   fdroid -> F-Droid API /api/v1/packages/{package} se suggested version,
//             canonical repo APK URL, HEAD se exact size + last-modified.
//   play/web/none -> guide/link entry hi rahegi (resolveStatus
//             'not-applicable'), nakli download kabhi nahi.
//
// Jo resolve na ho uske apk fields null rehte hain aur wajah
// resolveError mein likhi jaati hai. Script dobara chalne layak hai:
// pehle se resolved entries skip hoti hain (--force se dobara,
// --enrich se sirf missing changelog/sha256 bharne ke liye API try).
// Result catalog/app-catalog.json mein merge hota hai aur wahi file
// app/assets/app-catalog.json mein copy hoti hai (bundled asset).
//
// Usage:
//   node scripts/resolve_app_catalog.mjs [--only=github|fdroid]
//     [--limit=N] [--force] [--enrich] [--no-web-fallback]
//     [--concurrency=N]
// GITHUB_TOKEN env ho toh API ke liye use hota hai (zaroori nahi).

import { readFileSync, renameSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const catalogPath = join(here, '..', 'catalog', 'app-catalog.json');
const assetPath = join(here, '..', 'app', 'assets', 'app-catalog.json');

const args = new Set(process.argv.slice(2));
const opt = (name, fallback = null) => {
  const hit = [...args].find((a) => a.startsWith(`--${name}=`));
  return hit ? hit.split('=').slice(1).join('=') : fallback;
};
const ONLY = opt('only');
const LIMIT = Number(opt('limit', '0')) || 0;
const FORCE = args.has('--force');
const ENRICH = args.has('--enrich');
const WEB_FALLBACK = !args.has('--no-web-fallback');
const CONCURRENCY = Math.max(1, Math.min(8, Number(opt('concurrency', '4')) || 4));
const CHANGELOG_CAP = 3000;
const UA = 'KadakStore-CatalogResolver/1.0 (+https://techkadak.github.io/)';

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function fetchWithRetry(url, options = {}, retries = 2) {
  let lastError;
  for (let attempt = 0; attempt <= retries; attempt++) {
    try {
      const res = await fetch(url, {
        ...options,
        headers: { 'User-Agent': UA, ...(options.headers ?? {}) },
        signal: AbortSignal.timeout(25000),
      });
      if (res.status >= 500 && attempt < retries) {
        await sleep(1000 * (attempt + 1) ** 2);
        continue;
      }
      return res;
    } catch (e) {
      lastError = e;
      if (attempt < retries) await sleep(1000 * (attempt + 1) ** 2);
    }
  }
  throw lastError ?? new Error(`fetch fail: ${url}`);
}

// --- APK asset chunav: Dart wale _scoreApk jaisa hi scoring ---
export function scoreApk(name) {
  const lower = name.toLowerCase();
  if (!lower.endsWith('.apk')) return -1;
  let score = 10;
  if (lower.includes('arm64-v8a') || lower.includes('arm64')) score += 50;
  else if (lower.includes('universal')) score += 45;
  else if (lower.includes('armeabi-v7a')) score += 20;
  else if (lower.includes('x86')) score -= 10;
  if (lower.includes('release') || lower.includes('signed')) score += 15;
  if (lower.includes('debug') || lower.includes('unsigned')) score -= 30;
  return score;
}

export function extractSha256(text, fileName) {
  if (!text) return null;
  const escaped = fileName.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const before = new RegExp(`([a-fA-F0-9]{64})\\s+\\*?${escaped}`, 'i').exec(text);
  if (before) return before[1].toLowerCase();
  const after = new RegExp(`${escaped}[^\\n]*?([a-fA-F0-9]{64})`, 'i').exec(text);
  if (after) return after[1].toLowerCase();
  const generic = /sha-?256\s*[:=]\s*`?([a-fA-F0-9]{64})`?/i.exec(text);
  return generic ? generic[1].toLowerCase() : null;
}

const versionFromTag = (tag) => tag.replace(/^v(?=\d)/i, '');
const capChangelog = (text) =>
  text && text.trim() ? text.trim().slice(0, CHANGELOG_CAP) : null;

function applyResolved(entry, data) {
  entry.apkUrl = data.apkUrl ?? null;
  entry.apkFileName = data.apkFileName ?? null;
  entry.apkSizeBytes = data.apkSizeBytes ?? null;
  entry.latestVersion = data.latestVersion ?? entry.latestVersion ?? null;
  entry.releaseTag = data.releaseTag ?? null;
  entry.releaseDate = data.releaseDate ?? null;
  entry.changelog = data.changelog ?? null;
  entry.sha256 = data.sha256 ?? null;
  entry.apkAssets = data.apkAssets ?? [];
  if (data.versionCode != null) entry.versionCode = data.versionCode;
  if (data.packageName) entry.packageName = data.packageName;
  entry.resolveStatus = data.apkUrl ? 'resolved' : 'unresolved';
  entry.resolveMethod = data.method;
  entry.resolveError = data.apkUrl ? null : (data.error ?? 'APK nahi mila');
  entry.resolvedAt = new Date().toISOString();
}

// --- GitHub API ---
let githubRateLimited = false;

async function resolveGithubApi(entry) {
  const headers = { Accept: 'application/vnd.github+json' };
  if (process.env.GITHUB_TOKEN) {
    headers.Authorization = `Bearer ${process.env.GITHUB_TOKEN}`;
  }
  const res = await fetchWithRetry(
    `https://api.github.com/repos/${entry.repo}/releases?per_page=10`,
    { headers },
  );
  if (res.status === 403 || res.status === 429) {
    const remaining = res.headers.get('x-ratelimit-remaining');
    if (remaining === '0' || res.status === 429) {
      githubRateLimited = true;
      const reset = res.headers.get('x-ratelimit-reset');
      const resetText = reset
        ? ` (reset ${new Date(Number(reset) * 1000).toISOString()})`
        : '';
      throw Object.assign(new Error(`github api rate limit${resetText}`), {
        rateLimited: true,
      });
    }
    throw new Error(`github api HTTP ${res.status}`);
  }
  if (res.status === 404) {
    return { method: 'github-api', error: 'repo ya releases nahi mile (404)' };
  }
  if (!res.ok) throw new Error(`github api HTTP ${res.status}`);

  const releases = (await res.json()).filter((r) => !r.draft);
  if (releases.length === 0) {
    return { method: 'github-api', error: 'koi release nahi hai' };
  }
  const withApks = releases.map((rel) => {
    const body = rel.body ?? '';
    const apks = (rel.assets ?? [])
      .filter((a) => a.name?.toLowerCase().endsWith('.apk'))
      .map((a) => {
        const digest = /^sha256:([a-fA-F0-9]{64})$/i.exec(a.digest ?? '');
        return {
          name: a.name,
          url: a.browser_download_url,
          sizeBytes: a.size ?? null,
          sha256: digest ? digest[1].toLowerCase() : extractSha256(body, a.name),
          score: scoreApk(a.name),
        };
      })
      .sort((x, y) => y.score - x.score);
    return { rel, apks };
  });
  const chosen =
    withApks.find((r) => !r.rel.prerelease && r.apks.length > 0) ??
    withApks.find((r) => r.apks.length > 0) ??
    withApks.find((r) => !r.rel.prerelease) ??
    withApks[0];
  const { rel, apks } = chosen;
  const primary = apks[0] ?? null;
  return {
    method: 'github-api',
    apkUrl: primary?.url ?? null,
    apkFileName: primary?.name ?? null,
    apkSizeBytes: primary?.sizeBytes ?? null,
    latestVersion: versionFromTag(rel.tag_name ?? '') || null,
    releaseTag: rel.tag_name ?? null,
    releaseDate: rel.published_at ?? null,
    changelog: capChangelog(rel.body),
    sha256: primary?.sha256 ?? null,
    apkAssets: apks.map(({ score, ...rest }) => rest),
    error: primary
      ? null
      : `latest ${releases.length} releases mein APK asset nahi (tag ${rel.tag_name})`,
  };
}

// --- GitHub web fallback (official release pages, API rate-limit par) ---
function decodeEntities(text) {
  return text
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#39;|&apos;/g, "'")
    .replace(/&nbsp;/g, ' ')
    .replace(/&amp;/g, '&');
}

async function headSize(url) {
  try {
    const res = await fetchWithRetry(url, { method: 'HEAD' }, 1);
    if (!res.ok) return { sizeBytes: null, lastModified: null, status: res.status };
    const len = Number(res.headers.get('content-length'));
    return {
      sizeBytes: Number.isFinite(len) && len > 0 ? len : null,
      lastModified: res.headers.get('last-modified'),
      status: res.status,
    };
  } catch {
    return { sizeBytes: null, lastModified: null, status: 0 };
  }
}

async function resolveGithubWeb(entry) {
  const latest = await fetchWithRetry(
    `https://github.com/${entry.repo}/releases/latest`,
    { redirect: 'manual' },
  );
  const location = latest.headers.get('location') ?? '';
  const tagMatch = /\/releases\/tag\/([^/?#]+)/.exec(location);
  if (!tagMatch) {
    return {
      method: 'github-web',
      error:
        latest.status === 404
          ? 'github par latest stable release nahi (shayad sirf prerelease ya koi release nahi)'
          : `github releases/latest HTTP ${latest.status}`,
    };
  }
  const tag = decodeURIComponent(tagMatch[1]);

  const assetsRes = await fetchWithRetry(
    `https://github.com/${entry.repo}/releases/expanded_assets/${encodeURIComponent(tag)}`,
  );
  if (!assetsRes.ok) {
    return {
      method: 'github-web',
      latestVersion: versionFromTag(tag),
      releaseTag: tag,
      error: `expanded_assets HTTP ${assetsRes.status}`,
    };
  }
  const html = await assetsRes.text();
  const hrefs = [...html.matchAll(/href="([^"]*\/releases\/download\/[^"]+)"/g)].map(
    (m) => decodeEntities(m[1]),
  );
  const apkHrefs = [...new Set(hrefs)].filter((h) =>
    h.toLowerCase().split('?')[0].endsWith('.apk'),
  );
  if (apkHrefs.length === 0) {
    return {
      method: 'github-web',
      latestVersion: versionFromTag(tag),
      releaseTag: tag,
      error: `latest release ${tag} mein APK asset nahi`,
    };
  }

  // Changelog + date releases.atom se (mile toh; na mile toh null, nakli nahi).
  let changelog = null;
  let releaseDate = null;
  try {
    const atomRes = await fetchWithRetry(
      `https://github.com/${entry.repo}/releases.atom`,
      {},
      1,
    );
    if (atomRes.ok) {
      const atom = await atomRes.text();
      for (const entryXml of atom.split('<entry>').slice(1)) {
        const link = /<link[^>]*href="([^"]+)"/.exec(entryXml)?.[1] ?? '';
        const linkTag = /\/releases\/tag\/([^/?#"]+)/.exec(link)?.[1];
        if (!linkTag || decodeURIComponent(linkTag) !== tag) continue;
        releaseDate = /<updated>([^<]+)<\/updated>/.exec(entryXml)?.[1] ?? null;
        const content = /<content[^>]*>([\s\S]*?)<\/content>/.exec(entryXml)?.[1];
        if (content) {
          const text = decodeEntities(content)
            .replace(/<br\s*\/?>/gi, '\n')
            .replace(/<\/(p|li|h\d|tr)>/gi, '\n')
            .replace(/<[^>]+>/g, '')
            .replace(/\n{3,}/g, '\n\n');
          changelog = capChangelog(text);
        }
        break;
      }
    }
  } catch {
    // atom na mile toh bhi APK resolve valid hai
  }

  const assets = [];
  for (const href of apkHrefs) {
    const url = href.startsWith('http') ? href : `https://github.com${href}`;
    const name = decodeURIComponent(url.split('/').pop().split('?')[0]);
    const { sizeBytes } = await headSize(url);
    assets.push({
      name,
      url,
      sizeBytes,
      sha256: extractSha256(changelog, name),
      score: scoreApk(name),
    });
  }
  assets.sort((x, y) => y.score - x.score);
  const primary = assets[0];
  return {
    method: 'github-web',
    apkUrl: primary.url,
    apkFileName: primary.name,
    apkSizeBytes: primary.sizeBytes,
    latestVersion: versionFromTag(tag),
    releaseTag: tag,
    releaseDate,
    changelog,
    sha256: primary.sha256,
    apkAssets: assets.map(({ score, ...rest }) => rest),
  };
}

async function resolveGithub(entry) {
  if (!githubRateLimited) {
    try {
      return await resolveGithubApi(entry);
    } catch (e) {
      if (!e.rateLimited) {
        return { method: 'github-api', error: e.message };
      }
      if (!WEB_FALLBACK) return { method: 'github-api', error: e.message };
      // rate limit: neeche web fallback
    }
  } else if (!WEB_FALLBACK) {
    return { method: 'github-api', error: 'github api rate limit (skip)' };
  }
  try {
    return await resolveGithubWeb(entry);
  } catch (e) {
    return { method: 'github-web', error: `github web fallback fail: ${e.message}` };
  }
}

// --- F-Droid ---
async function resolveFdroid(entry) {
  const pkg = entry.packageName;
  const res = await fetchWithRetry(`https://f-droid.org/api/v1/packages/${pkg}`);
  if (res.status === 404) {
    return { method: 'fdroid-api', error: `f-droid par package nahi mila: ${pkg}` };
  }
  if (!res.ok) throw new Error(`f-droid api HTTP ${res.status}`);
  const data = await res.json();
  const versions = data.packages ?? [];
  if (versions.length === 0) {
    return { method: 'fdroid-api', error: 'f-droid par koi version nahi' };
  }
  const chosen =
    versions.find((v) => v.versionCode === data.suggestedVersionCode) ??
    [...versions].sort((a, b) => b.versionCode - a.versionCode)[0];
  const apkUrl = `https://f-droid.org/repo/${pkg}_${chosen.versionCode}.apk`;
  const head = await headSize(apkUrl);
  if (head.status !== 200) {
    return {
      method: 'fdroid-api',
      latestVersion: chosen.versionName ?? null,
      versionCode: chosen.versionCode,
      error: `f-droid APK file HEAD HTTP ${head.status}: ${apkUrl}`,
    };
  }
  const releaseDate = head.lastModified
    ? new Date(head.lastModified).toISOString()
    : null;
  return {
    method: 'fdroid-api',
    apkUrl,
    apkFileName: `${pkg}_${chosen.versionCode}.apk`,
    apkSizeBytes: head.sizeBytes,
    latestVersion: chosen.versionName ?? null,
    releaseTag: null,
    releaseDate,
    changelog: null,
    sha256: null,
    versionCode: chosen.versionCode,
    packageName: data.packageName ?? pkg,
    apkAssets: [
      {
        name: `${pkg}_${chosen.versionCode}.apk`,
        url: apkUrl,
        sizeBytes: head.sizeBytes,
        sha256: null,
      },
    ],
  };
}

// --- main ---
const catalog = JSON.parse(readFileSync(catalogPath, 'utf8'));
const apps = catalog.apps ?? [];

const queue = [];
for (const entry of apps) {
  if (entry.source === 'play' || entry.source === 'web' || entry.source === 'none') {
    entry.resolveStatus = 'not-applicable';
    entry.resolveMethod = null;
    entry.resolveError =
      entry.source === 'none'
        ? 'official link khaali hai — guide entry'
        : 'guide/link entry (store download nahi)';
    continue;
  }
  if (ONLY && entry.source !== ONLY) continue;
  const alreadyResolved = entry.resolveStatus === 'resolved' && entry.apkUrl;
  if (alreadyResolved && !FORCE) {
    const missingEnrich = !entry.changelog || !entry.sha256;
    if (!(ENRICH && entry.source === 'github' && missingEnrich)) continue;
  }
  queue.push(entry);
}
const work = LIMIT > 0 ? queue.slice(0, LIMIT) : queue;
console.log(
  `resolve queue: ${work.length} entries (github=${work.filter((e) => e.source === 'github').length}, ` +
    `fdroid=${work.filter((e) => e.source === 'fdroid').length}), concurrency=${CONCURRENCY}` +
    `${FORCE ? ', force' : ''}${ENRICH ? ', enrich' : ''}`,
);

let done = 0;
let cursor = 0;
async function worker() {
  while (cursor < work.length) {
    const entry = work[cursor++];
    try {
      const data =
        entry.source === 'github'
          ? await resolveGithub(entry)
          : await resolveFdroid(entry);
      // Enrich mode mein purana resolved data kharab nahi karna:
      // API fail ho toh purana apkUrl bana rahe.
      if (ENRICH && !FORCE && entry.apkUrl && !data.apkUrl) {
        entry.resolveError = null;
      } else {
        applyResolved(entry, data);
      }
    } catch (e) {
      if (!(ENRICH && entry.apkUrl)) {
        applyResolved(entry, {
          method: entry.source === 'github' ? 'github-api' : 'fdroid-api',
          error: e.message,
        });
      }
    }
    done++;
    if (done % 20 === 0 || done === work.length) {
      console.log(`  ${done}/${work.length} ho gaya`);
    }
    await sleep(120);
  }
}
await Promise.all(Array.from({ length: CONCURRENCY }, worker));

// Summary (poore catalog par, sirf is run par nahi)
const summary = {};
const reasons = {};
for (const entry of apps) {
  const key = `${entry.source}:${entry.resolveStatus ?? 'pending'}`;
  summary[key] = (summary[key] ?? 0) + 1;
  if (entry.resolveStatus === 'unresolved' && entry.resolveError) {
    const reason = entry.resolveError.replace(/:.*$/, '').slice(0, 90);
    reasons[reason] = (reasons[reason] ?? 0) + 1;
  }
}
catalog.resolvedAt = new Date().toISOString();
catalog.resolveSummary = summary;
catalog.resolveReasons = reasons;

const tmpPath = `${catalogPath}.tmp`;
writeFileSync(tmpPath, JSON.stringify(catalog, null, 2) + '\n');
renameSync(tmpPath, catalogPath);
// Phase 8: bundled asset minified (catalog/ wali pretty rehti hai).
writeFileSync(assetPath, JSON.stringify(catalog));

console.log('resolve summary:', JSON.stringify(summary));
console.log('unresolved wajah:', JSON.stringify(reasons, null, 1));
console.log(`likha: ${catalogPath} + ${assetPath}`);
