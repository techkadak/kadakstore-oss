#!/usr/bin/env node
// KadakStore premium update — catalog pipeline v2 ka pehla hissa.
//
// Website (techkadak.github.io) ka data.js hi single source of truth hai:
// wahan ke saare apps (real official icon, Hinglish tag/desc/limit/guide
// ke saath) yahan app catalog mein badle jaate hain. Har app ka source
// classify hota hai:
//   github  -> owner/repo nikla, release se asal APK resolve hoga
//   fdroid  -> F-Droid package id, F-Droid API se APK resolve hoga
//   play    -> sirf Play Store link (store mein download nahi, guide/link)
//   web     -> website/web-tool (guide/link entry, nakli download nahi)
//   none    -> link khaali, entry report mein aayegi, app mein nahi
//
// Agla hissa (network): github/fdroid entries ke liye asal APK URL, size,
// version, packageName resolve karke isi file mein bharna. Tab tak ye
// script bina network ke chalta hai aur sach wali ginti deta hai.
//
// Usage: node scripts/build_app_catalog.mjs [path/to/website/data.js]

import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const dataJsPath =
  process.argv[2] ??
  join(here, '..', '..', '..', 'techkadak-website', 'data.js');
const outPath = join(here, '..', 'catalog', 'app-catalog.json');

const raw = readFileSync(dataJsPath, 'utf8');

function extractArray(source, marker) {
  const start = source.indexOf(marker);
  if (start < 0) throw new Error(`${marker} nahi mila ${dataJsPath} mein`);
  const open = source.indexOf('[', start);
  let depth = 0;
  let inString = false;
  let escaped = false;
  for (let i = open; i < source.length; i++) {
    const ch = source[i];
    if (inString) {
      if (escaped) escaped = false;
      else if (ch === '\\') escaped = true;
      else if (ch === '"') inString = false;
      continue;
    }
    if (ch === '"') inString = true;
    else if (ch === '[' || ch === '{') depth++;
    else if (ch === ']' || ch === '}') {
      depth--;
      if (depth === 0) return JSON.parse(source.slice(open, i + 1));
    }
  }
  throw new Error(`${marker} ka array band nahi hua`);
}

function extractObject(source, marker) {
  const start = source.indexOf(marker);
  if (start < 0) return null;
  const open = source.indexOf('{', start);
  let depth = 0;
  let inString = false;
  let escaped = false;
  for (let i = open; i < source.length; i++) {
    const ch = source[i];
    if (inString) {
      if (escaped) escaped = false;
      else if (ch === '\\') escaped = true;
      else if (ch === '"') inString = false;
      continue;
    }
    if (ch === '"') inString = true;
    else if (ch === '{' || ch === '[') depth++;
    else if (ch === '}' || ch === ']') {
      depth--;
      if (depth === 0) return JSON.parse(source.slice(open, i + 1));
    }
  }
  return null;
}

export function classifyLink(link) {
  if (!link || !link.trim()) return { source: 'none' };
  let url;
  try {
    url = new URL(link.trim());
  } catch {
    return { source: 'none' };
  }
  const host = url.hostname.replace(/^www\./, '');
  if (host === 'github.com') {
    const parts = url.pathname.split('/').filter(Boolean);
    if (parts.length >= 2) {
      return { source: 'github', repo: `${parts[0]}/${parts[1]}` };
    }
    return { source: 'web' };
  }
  if (host === 'f-droid.org') {
    const parts = url.pathname.split('/').filter(Boolean);
    const pkg = parts[parts.length - 1];
    if (pkg && pkg.includes('.')) return { source: 'fdroid', packageName: pkg };
    return { source: 'web' };
  }
  if (host === 'play.google.com') {
    const pkg = url.searchParams.get('id');
    return pkg ? { source: 'play', packageName: pkg } : { source: 'web' };
  }
  return { source: 'web' };
}

const apps = extractArray(raw, 'window.TK_APPS=');
const latest = extractObject(raw, 'window.TK_LATEST=');

// Dobara build par resolve kiya hua data na ude: purane catalog se
// resolved fields carry karo jab slug+source+repo/package waisa hi ho.
const RESOLVED_FIELDS = [
  'apkUrl', 'apkFileName', 'apkSizeBytes', 'latestVersion', 'sha256',
  'releaseTag', 'releaseDate', 'changelog', 'apkAssets', 'versionCode',
  'resolveStatus', 'resolveMethod', 'resolveError', 'resolvedAt',
];
const previousBySlug = new Map();
if (existsSync(outPath)) {
  try {
    const prev = JSON.parse(readFileSync(outPath, 'utf8'));
    for (const entry of prev.apps ?? []) previousBySlug.set(entry.slug, entry);
  } catch {
    // purana catalog kharab ho toh fresh banao, resolve dobara chalega
  }
}

const seen = new Set();
const entries = [];
const counts = { github: 0, fdroid: 0, play: 0, web: 0, none: 0 };
let withIcon = 0;

for (const app of apps) {
  if (!app.slug || seen.has(app.slug)) {
    throw new Error(`Duplicate ya khaali slug: ${app.slug ?? app.name}`);
  }
  seen.add(app.slug);
  const cls = classifyLink(app.link);
  counts[cls.source]++;
  if (app.icon) withIcon++;
  const prev = previousBySlug.get(app.slug);
  const keepResolved =
    prev &&
    prev.source === cls.source &&
    (prev.repo ?? null) === (cls.repo ?? null) &&
    (prev.packageName ?? null) === (cls.packageName ?? prev.packageName ?? null);
  const carried = {};
  if (keepResolved) {
    for (const field of RESOLVED_FIELDS) {
      if (prev[field] !== undefined) carried[field] = prev[field];
    }
  }
  entries.push({
    slug: app.slug,
    name: app.name,
    category: app.cat ?? '',
    tag: app.tag ?? '',
    description: app.desc ?? '',
    limit: app.limit ?? '',
    guide: Array.isArray(app.guide) ? app.guide : [],
    iconUrl: app.icon ?? null,
    emoji: app.emoji ?? null,
    dateAdded: app.date ?? null,
    trending: app.trending === true,
    link: app.link ?? '',
    source: cls.source,
    repo: cls.repo ?? null,
    packageName: cls.packageName ?? null,
    // Network resolve phase mein bharenge — tab tak null, nakli nahi.
    // (Purana resolved data upar carried se wapas aa jata hai.)
    apkUrl: null,
    apkSizeBytes: null,
    latestVersion: null,
    sha256: null,
    ...carried,
  });
}

const catalog = {
  generatedAt: new Date().toISOString(),
  source: 'techkadak.github.io data.js (single source of truth)',
  totalApps: entries.length,
  withRealIcon: withIcon,
  counts,
  latestPost: latest,
  apps: entries,
};

writeFileSync(outPath, JSON.stringify(catalog, null, 2) + '\n');
console.log(
  `app-catalog.json: ${entries.length} apps, ${withIcon} real icon, ` +
    `github=${counts.github} fdroid=${counts.fdroid} play=${counts.play} ` +
    `web=${counts.web} none=${counts.none}`,
);
